# -*- coding: utf-8 -*-
"""
Simulation orchestration service for the cross-domain platform.

Implements ADAPTER-SPEC.md section 4/5/6:
  - POST /run      -> runs the "gmat_orbit -> nrlmsis -> drag" workflow
  - GET  /health   -> environment status

Start:  python service.py    (listens on 127.0.0.1:8765)
"""
import json
import math
import os
import random
import subprocess
import sys
import tempfile
import time
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


def _gmat_locations():
    """GMAT 位置：打包后（frozen）查找 exe 同目录的 GMAT 文件夹，开发模式用固定路径。"""
    if getattr(sys, "frozen", False):
        base = os.path.dirname(sys.executable)
        gmat_bin = os.path.join(base, "GMAT", "bin")
    else:
        gmat_bin = r"C:\Users\zhang\Documents\仿真平台\GMAT\bin"
    return os.path.join(gmat_bin, "GmatConsole.exe"), gmat_bin


GMAT_CONSOLE, GMAT_BIN = _gmat_locations()

MU = 398600.4415          # km^3/s^2
RE = 6378.137             # km (WGS84 equatorial)
WGS84_A = 6378137.0       # m
WGS84_F = 1.0 / 298.257223563

# ---------------------------------------------------------------- helpers

def _parse_iso(iso: str) -> datetime:
    s = iso.strip().replace("Z", "+00:00")
    return datetime.fromisoformat(s)


def _jd(dt: datetime) -> float:
    """Julian date (UTC)."""
    year, month = dt.year, dt.month
    day = dt.day + (dt.hour + (dt.minute + (dt.second + dt.microsecond / 1e6) / 60.0) / 60.0) / 24.0
    if month <= 2:
        year -= 1
        month += 12
    a = year // 100
    b = 2 - a + a // 4
    return math.floor(365.25 * (year + 4716)) + math.floor(30.6001 * (month + 1)) + day + b - 1524.5


def _gmst_rad(dt: datetime) -> float:
    """Greenwich mean sidereal time, radians."""
    d = _jd(dt) - 2451545.0
    deg = 280.46061837 + 360.98564736629 * d
    return math.radians(deg % 360.0)


def _eci_to_ecef(x: float, y: float, z: float, gmst: float):
    c, s = math.cos(gmst), math.sin(gmst)
    return (c * x + s * y, -s * x + c * y, z)


def _ecef_to_geodetic(x: float, y: float, z: float):
    """WGS84 geodetic lat(deg), lon(deg), height(m)."""
    e2 = WGS84_F * (2.0 - WGS84_F)
    lon = math.atan2(y, x)
    p = math.hypot(x, y)
    lat = math.atan2(z, p * (1.0 - e2))
    for _ in range(6):
        n = WGS84_A / math.sqrt(1.0 - e2 * math.sin(lat) ** 2)
        h = p / math.cos(lat) - n
        lat = math.atan2(z, p * (1.0 - e2 * n / (n + h)))
    n = WGS84_A / math.sqrt(1.0 - e2 * math.sin(lat) ** 2)
    h = p / math.cos(lat) - n
    return math.degrees(lat), math.degrees(lon), h


# ---------------------------------------------------------------- adapters

def adapter_gmat_orbit(params: dict):
    """Generate a GMAT script, run it headless, parse the ephemeris report."""
    alt_km = float(params.get("altitude_km", 550.0))
    inc_deg = float(params.get("inclination_deg", 51.6))
    epoch = _parse_iso(params.get("epoch", "2026-12-03T00:00:00Z"))
    duration_days = float(params.get("duration_days", 1.0))

    r = RE + alt_km
    v = math.sqrt(MU / r)
    vx = 0.0
    vy = v * math.cos(math.radians(inc_deg))
    vz = v * math.sin(math.radians(inc_deg))

    month_names = ["Jan", "Feb", "Mar", "Apr", "May", "Jun",
                   "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    gmat_epoch = "%02d %s %04d %02d:%02d:%06.3f" % (
        epoch.day, month_names[epoch.month - 1], epoch.year,
        epoch.hour, epoch.minute, epoch.second + epoch.microsecond / 1e6)

    tmpdir = tempfile.mkdtemp(prefix="sw_run_")
    report_path = os.path.join(tmpdir, "gmat_report.txt").replace("\\", "/")
    script_path = os.path.join(tmpdir, "run.script")

    lines = [
        "Create Spacecraft sat;",
        "Create ForceModel fm;",
        "Create Propagator prop;",
        "Create ReportFile rf;",
        "Create CoordinateSystem J2000CS;",
        "",
        "J2000CS.Origin = Earth;",
        "J2000CS.Axes = MJ2000Eq;",
        "",
        "sat.CoordinateSystem = J2000CS;",
        "sat.DateFormat = UTCGregorian;",
        "sat.Epoch = '%s';" % gmat_epoch,
        "sat.X = %.10f;" % r,
        "sat.Y = 0;",
        "sat.Z = 0;",
        "sat.VX = 0;",
        "sat.VY = %.10f;" % vy,
        "sat.VZ = %.10f;" % vz,
        "",
        "fm.CentralBody = Earth;",
        "fm.PointMasses = {Earth};",
        "fm.Drag.AtmosphereModel = None;",
        "fm.SRP = Off;",
        "prop.FM = fm;",
        "",
        "rf.Filename = '%s';" % report_path,
        "rf.Add = {sat.ElapsedSecs, sat.J2000CS.X, sat.J2000CS.Y, sat.J2000CS.Z, sat.J2000CS.VX, sat.J2000CS.VY, sat.J2000CS.VZ};",
        "rf.WriteHeaders = On;",
        "rf.Precision = 12;",
        "rf.LeftJustify = On;",
        "rf.ZeroFill = Off;",
        "",
        "BeginMissionSequence",
        "Propagate prop(sat) {sat.ElapsedSecs = %.1f}" % (duration_days * 86400.0),
        "",
    ]
    with open(script_path, "w", encoding="ascii", newline="\r\n") as fh:
        fh.write("\r\n".join(lines))

    proc = subprocess.run(
        [GMAT_CONSOLE, "--run", script_path],
        cwd=GMAT_BIN, capture_output=True, text=True, timeout=1800)

    points = []
    if not os.path.exists(report_path):
        raise RuntimeError("GMAT did not produce a report. stdout tail:\n" + "\n".join(proc.stdout.splitlines()[-15:]))
    with open(report_path, "r", encoding="utf-8") as fh:
        rows = fh.read().splitlines()
    for line in rows[1:]:
        parts = line.split()
        if len(parts) < 7:
            continue
        try:
            vals = [float(p) for p in parts[:7]]
        except ValueError:
            continue
        t, x, y, z, vx, vy, vz = vals
        points.append({
            "t_sec": t,
            "x_km": x, "y_km": y, "z_km": z,
            "vx_kms": vx, "vy_kms": vy, "vz_kms": vz,
        })
    if not points:
        raise RuntimeError("GMAT report empty. stdout tail:\n" + "\n".join(proc.stdout.splitlines()[-15:]))
    return {"epoch": epoch.isoformat().replace("+00:00", "Z"), "points": points}


def adapter_nrlmsis(points: list, epoch: datetime, params: dict):
    from nrlmsise00 import msise_model
    f107a = float(params.get("f107a", 150.0))
    f107 = float(params.get("f107", 150.0))
    ap = float(params.get("ap", 4.0))
    out = []
    for p in points:
        dt = epoch + timedelta(seconds=p["t_sec"])
        gmst = _gmst_rad(dt)
        ex, ey, ez = _eci_to_ecef(p["x_km"] * 1000.0, p["y_km"] * 1000.0, p["z_km"] * 1000.0, gmst)
        lat, lon, h = _ecef_to_geodetic(ex, ey, ez)
        row = msise_model(dt, h / 1000.0, lat, lon, f107a, f107, ap, method="gtd7d")[0]
        rho = row[5] * 1000.0  # g/cm3 -> kg/m3
        p["alt_km"] = h / 1000.0
        p["lat_deg"] = lat
        p["lon_deg"] = lon
        p["rho"] = rho
        out.append(p)
    return out


def adapter_drag(points: list, params: dict):
    cd = float(params.get("drag_coefficient", 2.2))
    am = float(params.get("area_to_mass", 0.01))  # m^2/kg
    for p in points:
        vx = p["vx_kms"] * 1000.0
        vy = p["vy_kms"] * 1000.0
        vz = p["vz_kms"] * 1000.0
        v = math.sqrt(vx * vx + vy * vy + vz * vz)
        a = 0.5 * p["rho"] * cd * am * v * v
        p["v_mag"] = v
        p["drag_m_s2"] = a
        p["ax_drag"] = -a * vx / v if v > 0 else 0.0
        p["ay_drag"] = -a * vy / v if v > 0 else 0.0
        p["az_drag"] = -a * vz / v if v > 0 else 0.0
    return points


# ---------------------------------------------------------------- workflow

MODELS = [
    {
        "model_id": "gmat_orbit",
        "model_name": "GMAT Debris Orbit",
        "category": "astrodynamics",
        "inputs": {
            "altitude_km": {"unit": "公里", "default": 550.0, "min": 100.0, "max": 40000.0},
            "inclination_deg": {"unit": "度", "default": 51.6, "min": 0.0, "max": 180.0},
            "epoch": {"unit": "ISO8601 UTC 时间", "default": "2026-12-03T00:00:00Z"},
            "duration_days": {"unit": "天", "default": 1.0, "min": 0.01, "max": 30.0},
        },
        "outputs": ["t", "x", "y", "z", "vx", "vy", "vz"],
    },
    {
        "model_id": "nrlmsis",
        "model_name": "NRLMSIS Atmosphere",
        "category": "atmosphere",
        "inputs": {
            "f107": {"unit": "sfu", "default": 150.0, "min": 50.0, "max": 300.0},
            "f107a": {"unit": "sfu", "default": 150.0, "min": 50.0, "max": 300.0},
            "ap": {"unit": "nT", "default": 4.0, "min": 0.0, "max": 400.0},
        },
        "outputs": ["rho"],
    },
    {
        "model_id": "drag",
        "model_name": "Drag Force",
        "category": "forces",
        "inputs": {
            "drag_coefficient": {"unit": "无量纲", "default": 2.2, "min": 0.1, "max": 5.0},
            "area_to_mass": {"unit": "平方米/千克", "default": 0.01, "min": 0.0001, "max": 1.0},
        },
        "outputs": ["drag_m_s2"],
    },
    {
        "model_id": "climate_balance",
        "model_name": "气候辐射平衡",
        "category": "climate",
        "inputs": {
            "solar_constant": {"unit": "W/m²", "default": 1361.0, "min": 1200.0, "max": 1500.0},
            "albedo_min": {"unit": "无量纲", "default": 0.1, "min": 0.0, "max": 0.6},
            "albedo_max": {"unit": "无量纲", "default": 0.7, "min": 0.4, "max": 1.0},
            "greenhouse_forcing": {"unit": "W/m²", "default": 150.0, "min": 0.0, "max": 500.0},
        },
        "outputs": ["temperature_K"],
    },
    {
        "model_id": "ecosystem_logistic",
        "model_name": "生态种群增长",
        "category": "ecosystem",
        "inputs": {
            "growth_rate": {"unit": "1/天", "default": 0.15, "min": 0.01, "max": 1.0},
            "carrying_capacity": {"unit": "只", "default": 1000.0, "min": 10.0, "max": 100000.0},
            "initial_population": {"unit": "只", "default": 50.0, "min": 1.0, "max": 10000.0},
            "days": {"unit": "天", "default": 100.0, "min": 5.0, "max": 1000.0},
        },
        "outputs": ["population"],
    },
    {
        "model_id": "fluid_pipe",
        "model_name": "管道流动",
        "category": "fluid",
        "inputs": {
            "pressure_drop": {"unit": "Pa", "default": 100000.0, "min": 1000.0, "max": 10000000.0},
            "pipe_length": {"unit": "m", "default": 100.0, "min": 1.0, "max": 10000.0},
            "viscosity": {"unit": "Pa·s", "default": 0.001, "min": 0.0001, "max": 1.0},
            "diameter_min": {"unit": "m", "default": 0.01, "min": 0.001, "max": 0.1},
            "diameter_max": {"unit": "m", "default": 0.2, "min": 0.05, "max": 1.0},
        },
        "outputs": ["flow_rate_m3_s"],
    },
    {
        "model_id": "aero_liftdrag",
        "model_name": "翼型升阻力",
        "category": "aerodynamics",
        "inputs": {
            "air_density": {"unit": "kg/m³", "default": 1.225, "min": 0.01, "max": 2.0},
            "airspeed": {"unit": "m/s", "default": 60.0, "min": 5.0, "max": 300.0},
            "wing_area": {"unit": "m²", "default": 20.0, "min": 1.0, "max": 500.0},
            "lift_slope": {"unit": "1/度", "default": 0.1, "min": 0.02, "max": 0.15},
            "zero_lift_cd": {"unit": "无量纲", "default": 0.02, "min": 0.001, "max": 0.1},
        },
        "outputs": ["lift_N", "drag_N"],
    },
    {
        "model_id": "circuit_rc",
        "model_name": "RC 电路放电",
        "category": "circuit",
        "inputs": {
            "resistance": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
            "capacitance": {"unit": "法拉", "default": 0.0001, "min": 1e-06, "max": 0.01},
            "initial_voltage": {"unit": "伏特", "default": 12.0, "min": 0.1, "max": 1000.0},
            "duration_s": {"unit": "秒", "default": 1.0, "min": 0.01, "max": 100.0},
        },
        "outputs": ["voltage_V"],
    },
    {
        "model_id": "hohmann_transfer",
        "model_name": "霍曼转移轨道",
        "category": "aerospace",
        "inputs": {
            "start_altitude_km": {"unit": "公里", "default": 400.0, "min": 100.0, "max": 10000.0},
            "target_alt_min_km": {"unit": "公里", "default": 500.0, "min": 200.0, "max": 20000.0},
            "target_alt_max_km": {"unit": "公里", "default": 36000.0, "min": 1000.0, "max": 100000.0},
        },
        "outputs": ["delta_v_kms"],
    },
    {
        "model_id": "rocket_equation",
        "model_name": "火箭方程",
        "category": "aerospace",
        "inputs": {
            "specific_impulse_s": {"unit": "秒", "default": 300.0, "min": 100.0, "max": 1000.0},
            "mass_ratio_min": {"unit": "无量纲", "default": 2.0, "min": 1.1, "max": 10.0},
            "mass_ratio_max": {"unit": "无量纲", "default": 30.0, "min": 2.0, "max": 100.0},
        },
        "outputs": ["delta_v_kms"],
    },
    {
        "model_id": "entry_heating",
        "model_name": "再入气动加热",
        "category": "aerospace",
        "inputs": {
            "velocity_km_s": {"unit": "公里/秒", "default": 7.8, "min": 3.0, "max": 12.0},
            "nose_radius_m": {"unit": "米", "default": 0.5, "min": 0.05, "max": 5.0},
            "alt_min_km": {"unit": "公里", "default": 60.0, "min": 30.0, "max": 100.0},
            "alt_max_km": {"unit": "公里", "default": 110.0, "min": 60.0, "max": 150.0},
        },
        "outputs": ["heat_flux_W_m2"],
    },
    {
        "model_id": "greenhouse_forcing",
        "model_name": "温室效应",
        "category": "climate",
        "inputs": {
            "co2_min_ppm": {"unit": "ppm", "default": 280.0, "min": 100.0, "max": 400.0},
            "co2_max_ppm": {"unit": "ppm", "default": 1200.0, "min": 400.0, "max": 5000.0},
            "climate_sensitivity_K": {"unit": "开尔文", "default": 3.0, "min": 1.0, "max": 6.0},
        },
        "outputs": ["forcing_W_m2", "warming_K"],
    },
    {
        "model_id": "cloud_albedo",
        "model_name": "云层反照效应",
        "category": "climate",
        "inputs": {
            "solar_constant": {"unit": "W/m²", "default": 1361.0, "min": 1200.0, "max": 1500.0},
            "cloud_albedo": {"unit": "无量纲", "default": 0.55, "min": 0.2, "max": 0.9},
            "ground_albedo": {"unit": "无量纲", "default": 0.1, "min": 0.0, "max": 0.4},
            "greenhouse_forcing": {"unit": "W/m²", "default": 150.0, "min": 0.0, "max": 500.0},
        },
        "outputs": ["temperature_K"],
    },
    {
        "model_id": "enso_recharge",
        "model_name": "厄尔尼诺-南方涛动 (ENSO)",
        "category": "climate",
        "inputs": {
            "growth_rate": {"unit": "1/月", "default": 0.05, "min": 0.0, "max": 0.2},
            "coupling": {"unit": "1/月", "default": 0.17, "min": 0.0, "max": 0.5},
            "feedback": {"unit": "1/月", "default": -0.1, "min": -0.5, "max": 0.0},
            "damping": {"unit": "1/月", "default": -0.05, "min": -0.2, "max": 0.0},
            "months": {"unit": "月", "default": 240.0, "min": 24.0, "max": 600.0},
        },
        "outputs": ["sst_anomaly_K", "heat_content"],
    },
    {
        "model_id": "cyclone_mpi",
        "model_name": "热带气旋最大潜在强度",
        "category": "climate",
        "inputs": {
            "sst_min_C": {"unit": "摄氏度", "default": 26.0, "min": 20.0, "max": 30.0},
            "sst_max_C": {"unit": "摄氏度", "default": 32.0, "min": 26.0, "max": 35.0},
            "relative_humidity": {"unit": "无量纲", "default": 0.8, "min": 0.3, "max": 1.0},
            "outflow_temp_K": {"unit": "开尔文", "default": 200.0, "min": 180.0, "max": 230.0},
            "ck_cd_ratio": {"unit": "无量纲", "default": 0.8, "min": 0.3, "max": 1.5},
        },
        "outputs": ["max_wind_m_s"],
    },
    {
        "model_id": "sea_level_rise",
        "model_name": "海平面上升",
        "category": "climate",
        "inputs": {
            "warming_max_K": {"unit": "开尔文", "default": 5.0, "min": 0.5, "max": 10.0},
            "ocean_depth_m": {"unit": "米", "default": 3700.0, "min": 100.0, "max": 11000.0},
            "expansion_coeff": {"unit": "1/K", "default": 0.000214, "min": 0.00005, "max": 0.0005},
        },
        "outputs": ["sea_level_rise_m"],
    },
    {
        "model_id": "lotka_volterra",
        "model_name": "捕食者-猎物模型",
        "category": "ecosystem",
        "inputs": {
            "prey_growth": {"unit": "1/月", "default": 0.1, "min": 0.01, "max": 0.5},
            "predation": {"unit": "1/月", "default": 0.02, "min": 0.001, "max": 0.1},
            "predator_efficiency": {"unit": "1/月", "default": 0.01, "min": 0.001, "max": 0.05},
            "predator_death": {"unit": "1/月", "default": 0.1, "min": 0.01, "max": 0.5},
            "prey0": {"unit": "只", "default": 40.0, "min": 1.0, "max": 1000.0},
            "predator0": {"unit": "只", "default": 9.0, "min": 1.0, "max": 500.0},
            "months": {"unit": "月", "default": 200.0, "min": 12.0, "max": 600.0},
        },
        "outputs": ["prey", "predator"],
    },
    {
        "model_id": "competition_two",
        "model_name": "种间竞争模型",
        "category": "ecosystem",
        "inputs": {
            "r1": {"unit": "1/月", "default": 0.5, "min": 0.05, "max": 2.0},
            "r2": {"unit": "1/月", "default": 0.4, "min": 0.05, "max": 2.0},
            "k1": {"unit": "只", "default": 100.0, "min": 10.0, "max": 10000.0},
            "k2": {"unit": "只", "default": 80.0, "min": 10.0, "max": 10000.0},
            "competition_1_on_2": {"unit": "无量纲", "default": 0.6, "min": 0.0, "max": 2.0},
            "competition_2_on_1": {"unit": "无量纲", "default": 0.7, "min": 0.0, "max": 2.0},
            "months": {"unit": "月", "default": 60.0, "min": 6.0, "max": 300.0},
        },
        "outputs": ["species_1", "species_2"],
    },
    {
        "model_id": "sir_epidemic",
        "model_name": "SIR 传染病模型",
        "category": "ecosystem",
        "inputs": {
            "beta": {"unit": "1/天", "default": 0.3, "min": 0.01, "max": 1.0},
            "gamma": {"unit": "1/天", "default": 0.1, "min": 0.01, "max": 0.5},
            "population": {"unit": "人", "default": 10000.0, "min": 100.0, "max": 10000000.0},
            "initial_infected": {"unit": "人", "default": 10.0, "min": 1.0, "max": 100000.0},
            "days": {"unit": "天", "default": 150.0, "min": 10.0, "max": 1000.0},
        },
        "outputs": ["susceptible", "infected", "recovered"],
    },
    {
        "model_id": "trophic_pyramid",
        "model_name": "营养级能量金字塔",
        "category": "ecosystem",
        "inputs": {
            "levels": {"unit": "级", "default": 6.0, "min": 2.0, "max": 10.0},
            "base_energy_kj": {"unit": "千焦", "default": 10000.0, "min": 100.0, "max": 1000000.0},
            "transfer_efficiency": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 0.3},
        },
        "outputs": ["energy_kj"],
    },
    {
        "model_id": "reynolds_number",
        "model_name": "雷诺数",
        "category": "fluid",
        "inputs": {
            "density": {"unit": "kg/m³", "default": 998.0, "min": 1.0, "max": 2000.0},
            "diameter_m": {"unit": "米", "default": 0.05, "min": 0.001, "max": 1.0},
            "viscosity": {"unit": "Pa·s", "default": 0.001, "min": 0.00001, "max": 1.0},
            "velocity_min": {"unit": "m/s", "default": 0.01, "min": 0.0, "max": 1.0},
            "velocity_max": {"unit": "m/s", "default": 2.0, "min": 0.1, "max": 100.0},
        },
        "outputs": ["reynolds"],
    },
    {
        "model_id": "bernoulli_flow",
        "model_name": "伯努利方程",
        "category": "fluid",
        "inputs": {
            "density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2000.0},
            "velocity_min": {"unit": "m/s", "default": 5.0, "min": 0.0, "max": 50.0},
            "velocity_max": {"unit": "m/s", "default": 100.0, "min": 10.0, "max": 500.0},
        },
        "outputs": ["dynamic_pressure_Pa"],
    },
    {
        "model_id": "boundary_layer",
        "model_name": "边界层厚度",
        "category": "fluid",
        "inputs": {
            "free_stream_m_s": {"unit": "m/s", "default": 10.0, "min": 0.5, "max": 200.0},
            "kinematic_viscosity": {"unit": "m²/s", "default": 1.5e-5, "min": 1e-6, "max": 1e-4},
            "plate_length_m": {"unit": "米", "default": 2.0, "min": 0.1, "max": 20.0},
        },
        "outputs": ["delta_m"],
    },
    {
        "model_id": "darcy_friction",
        "model_name": "达西-魏斯巴赫沿程损失",
        "category": "fluid",
        "inputs": {
            "pipe_length_m": {"unit": "米", "default": 100.0, "min": 1.0, "max": 10000.0},
            "diameter_m": {"unit": "米", "default": 0.1, "min": 0.01, "max": 1.0},
            "roughness_m": {"unit": "米", "default": 0.00015, "min": 0.000001, "max": 0.01},
            "density": {"unit": "kg/m³", "default": 998.0, "min": 1.0, "max": 2000.0},
            "viscosity": {"unit": "Pa·s", "default": 0.001, "min": 0.00001, "max": 1.0},
            "velocity_min": {"unit": "m/s", "default": 0.1, "min": 0.01, "max": 1.0},
            "velocity_max": {"unit": "m/s", "default": 5.0, "min": 0.5, "max": 50.0},
        },
        "outputs": ["head_loss_m"],
    },
    {
        "model_id": "cylinder_drag",
        "model_name": "圆柱绕流阻力",
        "category": "fluid",
        "inputs": {
            "diameter_m": {"unit": "米", "default": 0.1, "min": 0.01, "max": 2.0},
            "density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2000.0},
            "viscosity": {"unit": "Pa·s", "default": 1.8e-5, "min": 1e-6, "max": 1e-3},
            "velocity_min": {"unit": "m/s", "default": 0.1, "min": 0.01, "max": 5.0},
            "velocity_max": {"unit": "m/s", "default": 40.0, "min": 1.0, "max": 200.0},
        },
        "outputs": ["drag_N"],
    },
    {
        "model_id": "isa_atmosphere",
        "model_name": "国际标准大气 (ISA)",
        "category": "aerodynamics",
        "inputs": {
            "altitude_max_km": {"unit": "公里", "default": 20.0, "min": 1.0, "max": 50.0},
        },
        "outputs": ["temperature_K", "pressure_Pa", "density_kg_m3"],
    },
    {
        "model_id": "induced_drag",
        "model_name": "机翼诱导阻力",
        "category": "aerodynamics",
        "inputs": {
            "density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2.0},
            "airspeed": {"unit": "m/s", "default": 60.0, "min": 5.0, "max": 300.0},
            "wing_area": {"unit": "m²", "default": 20.0, "min": 1.0, "max": 500.0},
            "aspect_ratio": {"unit": "无量纲", "default": 8.0, "min": 2.0, "max": 20.0},
            "oswald_efficiency": {"unit": "无量纲", "default": 0.8, "min": 0.5, "max": 1.0},
            "cl_min": {"unit": "无量纲", "default": 0.0, "min": -0.5, "max": 0.5},
            "cl_max": {"unit": "无量纲", "default": 1.2, "min": 0.5, "max": 2.0},
        },
        "outputs": ["induced_drag_N"],
    },
    {
        "model_id": "mach_number",
        "model_name": "马赫数",
        "category": "aerodynamics",
        "inputs": {
            "true_airspeed_m_s": {"unit": "m/s", "default": 250.0, "min": 50.0, "max": 1000.0},
            "altitude_max_km": {"unit": "公里", "default": 20.0, "min": 1.0, "max": 50.0},
        },
        "outputs": ["mach"],
    },
    {
        "model_id": "rl_charge",
        "model_name": "RL 电路充电",
        "category": "circuit",
        "inputs": {
            "voltage_V": {"unit": "伏特", "default": 12.0, "min": 0.1, "max": 1000.0},
            "resistance": {"unit": "欧姆", "default": 100.0, "min": 1.0, "max": 1000000.0},
            "inductance_H": {"unit": "亨利", "default": 0.5, "min": 1e-4, "max": 10.0},
            "duration_s": {"unit": "秒", "default": 0.05, "min": 0.001, "max": 10.0},
        },
        "outputs": ["current_A"],
    },
    {
        "model_id": "rlc_oscillation",
        "model_name": "RLC 振荡电路",
        "category": "circuit",
        "inputs": {
            "voltage_V": {"unit": "伏特", "default": 12.0, "min": 0.1, "max": 1000.0},
            "resistance": {"unit": "欧姆", "default": 20.0, "min": 0.1, "max": 10000.0},
            "inductance_H": {"unit": "亨利", "default": 0.1, "min": 1e-4, "max": 10.0},
            "capacitance_F": {"unit": "法拉", "default": 1e-5, "min": 1e-9, "max": 0.01},
            "duration_s": {"unit": "秒", "default": 0.02, "min": 0.001, "max": 1.0},
        },
        "outputs": ["voltage_V"],
    },
    {
        "model_id": "ac_impedance",
        "model_name": "交流阻抗",
        "category": "circuit",
        "inputs": {
            "resistance": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
            "capacitance_F": {"unit": "法拉", "default": 1e-6, "min": 1e-9, "max": 0.01},
            "freq_min_hz": {"unit": "赫兹", "default": 10.0, "min": 1.0, "max": 1000.0},
            "freq_max_hz": {"unit": "赫兹", "default": 100000.0, "min": 1000.0, "max": 1000000.0},
        },
        "outputs": ["impedance_ohm"],
    },
    {
        "model_id": "lowpass_filter",
        "model_name": "低通滤波器频响",
        "category": "circuit",
        "inputs": {
            "resistance": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
            "capacitance_F": {"unit": "法拉", "default": 1e-6, "min": 1e-9, "max": 0.01},
            "freq_min_hz": {"unit": "赫兹", "default": 10.0, "min": 1.0, "max": 1000.0},
            "freq_max_hz": {"unit": "赫兹", "default": 100000.0, "min": 1000.0, "max": 1000000.0},
        },
        "outputs": ["gain_dB"],
    },
    {
        "model_id": "kepler_third_law",
        "model_name": "开普勒第三定律",
        "category": "aerospace",
        "inputs": {
            "alt_min_km": {"unit": "公里", "default": 200.0, "min": 100.0, "max": 1000.0},
            "alt_max_km": {"unit": "公里", "default": 40000.0, "min": 1000.0, "max": 100000.0},
        },
        "outputs": ["period_h"],
    },
    {
        "model_id": "escape_velocity",
        "model_name": "逃逸速度",
        "category": "aerospace",
        "inputs": {
            "alt_min_km": {"unit": "公里", "default": 0.0, "min": 0.0, "max": 1000.0},
            "alt_max_km": {"unit": "公里", "default": 100000.0, "min": 1000.0, "max": 400000.0},
        },
        "outputs": ["escape_velocity_kms"],
    },
    {
        "model_id": "hydrological_cycle",
        "model_name": "水循环蒸发",
        "category": "climate",
        "inputs": {
            "warming_max_K": {"unit": "开尔文", "default": 4.0, "min": 0.5, "max": 10.0},
            "base_evaporation": {"unit": "%", "default": 100.0, "min": 10.0, "max": 500.0},
            "evap_rate_per_k": {"unit": "1/K", "default": 0.07, "min": 0.01, "max": 0.2},
        },
        "outputs": ["evaporation_pct"],
    },
    {
        "model_id": "ocean_acidification",
        "model_name": "海洋酸化",
        "category": "climate",
        "inputs": {
            "co2_min_ppm": {"unit": "ppm", "default": 280.0, "min": 100.0, "max": 400.0},
            "co2_max_ppm": {"unit": "ppm", "default": 1200.0, "min": 400.0, "max": 5000.0},
            "ph_reference": {"unit": "pH", "default": 8.15, "min": 7.0, "max": 9.0},
            "ph_sensitivity": {"unit": "pH/ppm", "default": 0.002, "min": 0.0001, "max": 0.01},
        },
        "outputs": ["ocean_ph"],
    },
    {
        "model_id": "island_biogeography",
        "model_name": "岛屿生物地理学",
        "category": "ecosystem",
        "inputs": {
            "area_min_km2": {"unit": "平方公里", "default": 1.0, "min": 0.01, "max": 100.0},
            "area_max_km2": {"unit": "平方公里", "default": 100000.0, "min": 100.0, "max": 10000000.0},
            "constant_c": {"unit": "无量纲", "default": 10.0, "min": 1.0, "max": 100.0},
            "exponent_z": {"unit": "无量纲", "default": 0.3, "min": 0.05, "max": 0.5},
        },
        "outputs": ["species_richness"],
    },
    {
        "model_id": "metapopulation",
        "model_name": "集合种群 (Levins)",
        "category": "ecosystem",
        "inputs": {
            "colonization_rate": {"unit": "1/月", "default": 0.4, "min": 0.05, "max": 1.0},
            "extinction_rate": {"unit": "1/月", "default": 0.15, "min": 0.01, "max": 0.5},
            "initial_occupancy": {"unit": "无量纲", "default": 0.05, "min": 0.001, "max": 1.0},
            "months": {"unit": "月", "default": 60.0, "min": 6.0, "max": 300.0},
        },
        "outputs": ["occupancy"],
    },
    {
        "model_id": "stokes_settling",
        "model_name": "斯托克斯沉降",
        "category": "fluid",
        "inputs": {
            "diameter_min_mm": {"unit": "毫米", "default": 0.001, "min": 0.0001, "max": 0.01},
            "diameter_max_mm": {"unit": "毫米", "default": 1.0, "min": 0.01, "max": 5.0},
            "particle_density": {"unit": "kg/m³", "default": 2650.0, "min": 1000.0, "max": 20000.0},
            "fluid_density": {"unit": "kg/m³", "default": 998.0, "min": 1.0, "max": 2000.0},
            "viscosity": {"unit": "Pa·s", "default": 0.001, "min": 0.00001, "max": 1.0},
        },
        "outputs": ["settling_velocity_m_s"],
    },
    {
        "model_id": "open_channel_flow",
        "model_name": "明渠流动 (曼宁)",
        "category": "fluid",
        "inputs": {
            "channel_width_m": {"unit": "米", "default": 5.0, "min": 0.5, "max": 100.0},
            "channel_slope": {"unit": "无量纲", "default": 0.001, "min": 0.0001, "max": 0.1},
            "manning_n": {"unit": "无量纲", "default": 0.03, "min": 0.01, "max": 0.1},
            "depth_max_m": {"unit": "米", "default": 3.0, "min": 0.2, "max": 20.0},
        },
        "outputs": ["discharge_m3_s"],
    },
    {
        "model_id": "glide_ratio",
        "model_name": "滑翔比",
        "category": "aerodynamics",
        "inputs": {
            "zero_lift_cd": {"unit": "无量纲", "default": 0.02, "min": 0.001, "max": 0.1},
            "aspect_ratio": {"unit": "无量纲", "default": 8.0, "min": 2.0, "max": 20.0},
            "oswald_efficiency": {"unit": "无量纲", "default": 0.8, "min": 0.5, "max": 1.0},
            "cl_min": {"unit": "无量纲", "default": 0.1, "min": 0.0, "max": 0.5},
            "cl_max": {"unit": "无量纲", "default": 1.5, "min": 0.5, "max": 2.0},
        },
        "outputs": ["glide_ratio"],
    },
    {
        "model_id": "wind_turbine_power",
        "model_name": "风力机功率",
        "category": "aerodynamics",
        "inputs": {
            "rotor_radius_m": {"unit": "米", "default": 30.0, "min": 1.0, "max": 100.0},
            "air_density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2.0},
            "power_coefficient": {"unit": "无量纲", "default": 0.45, "min": 0.1, "max": 0.593},
            "wind_min_m_s": {"unit": "m/s", "default": 3.0, "min": 0.0, "max": 10.0},
            "wind_max_m_s": {"unit": "m/s", "default": 25.0, "min": 10.0, "max": 50.0},
        },
        "outputs": ["power_kw"],
    },
    {
        "model_id": "voltage_divider",
        "model_name": "电阻分压器",
        "category": "circuit",
        "inputs": {
            "input_voltage_V": {"unit": "伏特", "default": 12.0, "min": 0.1, "max": 1000.0},
            "r1_ohm": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
            "r2_min_ohm": {"unit": "欧姆", "default": 100.0, "min": 1.0, "max": 100000.0},
            "r2_max_ohm": {"unit": "欧姆", "default": 10000.0, "min": 100.0, "max": 10000000.0},
        },
        "outputs": ["output_voltage_V"],
    },
    {
        "model_id": "diode_iv",
        "model_name": "二极管伏安特性",
        "category": "circuit",
        "inputs": {
            "saturation_current_A": {"unit": "安培", "default": 1e-12, "min": 1e-15, "max": 1e-6},
            "ideality_factor": {"unit": "无量纲", "default": 1.5, "min": 1.0, "max": 2.5},
            "temperature_C": {"unit": "摄氏度", "default": 25.0, "min": -50.0, "max": 150.0},
            "voltage_min_V": {"unit": "伏特", "default": -0.5, "min": -2.0, "max": 0.0},
            "voltage_max_V": {"unit": "伏特", "default": 1.2, "min": 0.5, "max": 2.0},
        },
        "outputs": ["current_A"],
    },
    {
        "model_id": "sun_sync_inclination",
        "model_name": "太阳同步轨道倾角",
        "category": "aerospace",
        "inputs": {
            "alt_min_km": {"unit": "公里", "default": 300.0, "min": 200.0, "max": 1000.0},
            "alt_max_km": {"unit": "公里", "default": 2000.0, "min": 500.0, "max": 5000.0},
        },
        "outputs": ["inclination_deg"],
    },
    {
        "model_id": "coverage_swath",
        "model_name": "卫星对地覆盖",
        "category": "aerospace",
        "inputs": {
            "alt_min_km": {"unit": "公里", "default": 200.0, "min": 100.0, "max": 1000.0},
            "alt_max_km": {"unit": "公里", "default": 40000.0, "min": 1000.0, "max": 100000.0},
        },
        "outputs": ["coverage_diameter_km"],
    },
    {
        "model_id": "deorbit_time",
        "model_name": "轨道衰减时间",
        "category": "aerospace",
        "inputs": {
            "altitude_km": {"unit": "公里", "default": 450.0, "min": 150.0, "max": 1000.0},
            "area_to_mass": {"unit": "平方米/千克", "default": 0.02, "min": 0.0001, "max": 1.0},
            "drag_coefficient": {"unit": "无量纲", "default": 2.2, "min": 0.5, "max": 5.0},
            "altitude_drop_km": {"unit": "公里", "default": 200.0, "min": 10.0, "max": 500.0},
        },
        "outputs": ["decay_time_days"],
    },
    {
        "model_id": "carbon_cycle_box",
        "model_name": "碳循环箱模型",
        "category": "climate",
        "inputs": {
            "emissions_gtc_yr": {"unit": "GtC/年", "default": 10.0, "min": 0.0, "max": 50.0},
            "air_to_surface": {"unit": "1/年", "default": 0.12, "min": 0.01, "max": 0.5},
            "surface_to_air": {"unit": "1/年", "default": 0.10, "min": 0.01, "max": 0.5},
            "surface_to_deep": {"unit": "1/年", "default": 0.05, "min": 0.01, "max": 0.2},
            "deep_to_surface": {"unit": "1/年", "default": 0.02, "min": 0.001, "max": 0.1},
            "years": {"unit": "年", "default": 100.0, "min": 10.0, "max": 500.0},
        },
        "outputs": ["atmosphere_GtC", "surface_ocean_GtC", "deep_ocean_GtC"],
    },
    {
        "model_id": "ice_albedo_feedback",
        "model_name": "冰反照率反馈",
        "category": "climate",
        "inputs": {
            "solar_min": {"unit": "W/m²", "default": 1100.0, "min": 900.0, "max": 1300.0},
            "solar_max": {"unit": "W/m²", "default": 1500.0, "min": 1200.0, "max": 1800.0},
            "ice_albedo": {"unit": "无量纲", "default": 0.6, "min": 0.3, "max": 0.9},
            "water_albedo": {"unit": "无量纲", "default": 0.1, "min": 0.0, "max": 0.4},
            "transition_temp_K": {"unit": "开尔文", "default": 273.0, "min": 260.0, "max": 280.0},
            "transition_width_K": {"unit": "开尔文", "default": 8.0, "min": 1.0, "max": 20.0},
            "greenhouse_forcing": {"unit": "W/m²", "default": 150.0, "min": 0.0, "max": 500.0},
        },
        "outputs": ["temperature_K"],
    },
    {
        "model_id": "urban_heat_island",
        "model_name": "城市热岛效应",
        "category": "climate",
        "inputs": {
            "population_min": {"unit": "人", "default": 1000.0, "min": 100.0, "max": 100000.0},
            "population_max": {"unit": "人", "default": 10000000.0, "min": 100000.0, "max": 50000000.0},
            "intensity_coefficient": {"unit": "开尔文", "default": 1.5, "min": 0.5, "max": 4.0},
        },
        "outputs": ["heat_island_K"],
    },
    {
        "model_id": "allee_effect",
        "model_name": "阿利效应",
        "category": "ecosystem",
        "inputs": {
            "growth_rate": {"unit": "1/月", "default": 0.2, "min": 0.01, "max": 1.0},
            "carrying_capacity": {"unit": "只", "default": 100.0, "min": 10.0, "max": 10000.0},
            "allee_threshold": {"unit": "只", "default": 20.0, "min": 1.0, "max": 1000.0},
            "initial_population": {"unit": "只", "default": 15.0, "min": 1.0, "max": 10000.0},
            "months": {"unit": "月", "default": 100.0, "min": 12.0, "max": 600.0},
        },
        "outputs": ["population"],
    },
    {
        "model_id": "food_chain_3",
        "model_name": "三营养级食物链",
        "category": "ecosystem",
        "inputs": {
            "plant_growth": {"unit": "1/月", "default": 0.5, "min": 0.05, "max": 2.0},
            "plant_capacity": {"unit": "株", "default": 200.0, "min": 10.0, "max": 10000.0},
            "herbivore_predation": {"unit": "1/月", "default": 0.02, "min": 0.001, "max": 0.1},
            "carnivore_predation": {"unit": "1/月", "default": 0.03, "min": 0.001, "max": 0.1},
            "herbivore_efficiency": {"unit": "无量纲", "default": 0.15, "min": 0.01, "max": 0.5},
            "carnivore_efficiency": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 0.5},
            "herbivore_death": {"unit": "1/月", "default": 0.08, "min": 0.01, "max": 0.5},
            "carnivore_death": {"unit": "1/月", "default": 0.06, "min": 0.01, "max": 0.5},
            "months": {"unit": "月", "default": 200.0, "min": 12.0, "max": 600.0},
        },
        "outputs": ["plants", "herbivores", "carnivores"],
    },
    {
        "model_id": "shannon_index",
        "model_name": "香农多样性指数",
        "category": "ecosystem",
        "inputs": {
            "species_min": {"unit": "种", "default": 2.0, "min": 2.0, "max": 20.0},
            "species_max": {"unit": "种", "default": 50.0, "min": 3.0, "max": 200.0},
            "abundance_exponent": {"unit": "无量纲", "default": 1.0, "min": 0.0, "max": 3.0},
        },
        "outputs": ["shannon_index"],
    },
    {
        "model_id": "couette_flow",
        "model_name": "库埃特流",
        "category": "fluid",
        "inputs": {
            "plate_speed_m_s": {"unit": "m/s", "default": 1.0, "min": 0.1, "max": 10.0},
            "gap_height_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
        },
        "outputs": ["velocity_m_s"],
    },
    {
        "model_id": "hydraulic_jump",
        "model_name": "水跃",
        "category": "fluid",
        "inputs": {
            "froude_min": {"unit": "无量纲", "default": 1.2, "min": 1.0, "max": 3.0},
            "froude_max": {"unit": "无量纲", "default": 10.0, "min": 2.0, "max": 20.0},
        },
        "outputs": ["depth_ratio"],
    },
    {
        "model_id": "porous_media",
        "model_name": "多孔介质渗流",
        "category": "fluid",
        "inputs": {
            "permeability_min_m2": {"unit": "平方米", "default": 1e-12, "min": 1e-15, "max": 1e-10},
            "permeability_max_m2": {"unit": "平方米", "default": 1e-9, "min": 1e-12, "max": 1e-7},
            "cross_area_m2": {"unit": "平方米", "default": 1.0, "min": 0.1, "max": 1000.0},
            "head_difference_m": {"unit": "米", "default": 10.0, "min": 0.1, "max": 100.0},
            "flow_length_m": {"unit": "米", "default": 100.0, "min": 1.0, "max": 10000.0},
            "viscosity": {"unit": "Pa·s", "default": 0.001, "min": 0.00001, "max": 1.0},
        },
        "outputs": ["flow_rate_m3_s"],
    },
    {
        "model_id": "stall_speed",
        "model_name": "失速速度",
        "category": "aerodynamics",
        "inputs": {
            "wing_loading_min": {"unit": "N/m²", "default": 50.0, "min": 10.0, "max": 300.0},
            "wing_loading_max": {"unit": "N/m²", "default": 500.0, "min": 100.0, "max": 2000.0},
            "air_density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2.0},
            "max_lift_coefficient": {"unit": "无量纲", "default": 1.6, "min": 0.5, "max": 3.0},
        },
        "outputs": ["stall_speed_m_s"],
    },
    {
        "model_id": "propeller_thrust",
        "model_name": "螺旋桨推力",
        "category": "aerodynamics",
        "inputs": {
            "shaft_power_w": {"unit": "瓦特", "default": 100000.0, "min": 1000.0, "max": 10000000.0},
            "propeller_efficiency": {"unit": "无量纲", "default": 0.8, "min": 0.2, "max": 1.0},
            "airspeed_min_m_s": {"unit": "m/s", "default": 10.0, "min": 1.0, "max": 50.0},
            "airspeed_max_m_s": {"unit": "m/s", "default": 100.0, "min": 50.0, "max": 300.0},
        },
        "outputs": ["thrust_N"],
    },
    {
        "model_id": "parachute_descent",
        "model_name": "降落伞下降",
        "category": "aerodynamics",
        "inputs": {
            "mass_min_kg": {"unit": "千克", "default": 10.0, "min": 1.0, "max": 100.0},
            "mass_max_kg": {"unit": "千克", "default": 200.0, "min": 50.0, "max": 1000.0},
            "canopy_area_m2": {"unit": "平方米", "default": 50.0, "min": 1.0, "max": 500.0},
            "air_density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2.0},
            "drag_coefficient": {"unit": "无量纲", "default": 1.4, "min": 0.5, "max": 3.0},
        },
        "outputs": ["terminal_velocity_m_s"],
    },
    {
        "model_id": "pitot_static",
        "model_name": "皮托管空速",
        "category": "aerodynamics",
        "inputs": {
            "pressure_max_pa": {"unit": "帕斯卡", "default": 5000.0, "min": 100.0, "max": 100000.0},
            "air_density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2.0},
        },
        "outputs": ["airspeed_m_s"],
    },
    {
        "model_id": "wheatstone_bridge",
        "model_name": "惠斯通电桥",
        "category": "circuit",
        "inputs": {
            "input_voltage_V": {"unit": "伏特", "default": 5.0, "min": 0.1, "max": 100.0},
            "r1_ohm": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
            "r2_ohm": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
            "r3_ohm": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
            "rx_min_ohm": {"unit": "欧姆", "default": 500.0, "min": 1.0, "max": 100000.0},
            "rx_max_ohm": {"unit": "欧姆", "default": 1500.0, "min": 100.0, "max": 10000000.0},
        },
        "outputs": ["bridge_output_V"],
    },
    {
        "model_id": "opamp_gain",
        "model_name": "运算放大器",
        "category": "circuit",
        "inputs": {
            "input_resistance_ohm": {"unit": "欧姆", "default": 1000.0, "min": 100.0, "max": 1000000.0},
            "feedback_r_min_ohm": {"unit": "欧姆", "default": 1000.0, "min": 100.0, "max": 100000.0},
            "feedback_r_max_ohm": {"unit": "欧姆", "default": 100000.0, "min": 1000.0, "max": 10000000.0},
        },
        "outputs": ["gain"],
    },
    {
        "model_id": "transformer",
        "model_name": "理想变压器",
        "category": "circuit",
        "inputs": {
            "primary_voltage_V": {"unit": "伏特", "default": 220.0, "min": 1.0, "max": 10000.0},
            "turns_ratio_min": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 1.0},
            "turns_ratio_max": {"unit": "无量纲", "default": 5.0, "min": 0.1, "max": 20.0},
        },
        "outputs": ["secondary_voltage_V"],
    },
    {
        "model_id": "species_competition",
        "model_name": "物种竞争",
        "category": "ecosystem",
        "inputs": {
            "species_count": {"unit": "种", "default": 4.0, "min": 2.0, "max": 6.0},
            "growth_rate": {"unit": "1/月", "default": 0.5, "min": 0.05, "max": 2.0},
            "carrying_capacity": {"unit": "只", "default": 100.0, "min": 10.0, "max": 10000.0},
            "competition_coefficient": {"unit": "无量纲", "default": 0.5, "min": 0.0, "max": 2.0},
            "initial_population": {"unit": "只", "default": 10.0, "min": 1.0, "max": 10000.0},
            "months": {"unit": "月", "default": 80.0, "min": 6.0, "max": 300.0},
        },
        "outputs": ["species_1", "species_2", "species_3", "species_4", "species_5", "species_6"],
    },
    {
        "model_id": "ideal_gas_law",
        "model_name": "理想气体定律",
        "category": "thermo",
        "inputs": {
            "moles_mol": {"unit": "摩尔", "default": 1.0, "min": 0.01, "max": 100.0},
            "temperature_K": {"unit": "开尔文", "default": 300.0, "min": 100.0, "max": 2000.0},
            "volume_min_L": {"unit": "升", "default": 1.0, "min": 0.1, "max": 10.0},
            "volume_max_L": {"unit": "升", "default": 100.0, "min": 10.0, "max": 10000.0},
        },
        "outputs": ["pressure_Pa"],
    },
    {
        "model_id": "carnot_efficiency",
        "model_name": "卡诺循环效率",
        "category": "thermo",
        "inputs": {
            "hot_temp_K": {"unit": "开尔文", "default": 600.0, "min": 350.0, "max": 2000.0},
            "cold_min_K": {"unit": "开尔文", "default": 273.0, "min": 100.0, "max": 400.0},
            "cold_max_K": {"unit": "开尔文", "default": 550.0, "min": 300.0, "max": 1000.0},
        },
        "outputs": ["efficiency"],
    },
    {
        "model_id": "otto_cycle",
        "model_name": "奥托循环",
        "category": "thermo",
        "inputs": {
            "ratio_min": {"unit": "无量纲", "default": 4.0, "min": 2.0, "max": 10.0},
            "ratio_max": {"unit": "无量纲", "default": 15.0, "min": 8.0, "max": 20.0},
            "gamma_ratio": {"unit": "无量纲", "default": 1.4, "min": 1.2, "max": 1.67},
        },
        "outputs": ["efficiency"],
    },
    {
        "model_id": "rankine_efficiency",
        "model_name": "朗肯循环",
        "category": "thermo",
        "inputs": {
            "condenser_temp_K": {"unit": "开尔文", "default": 310.0, "min": 280.0, "max": 400.0},
            "boiler_min_K": {"unit": "开尔文", "default": 400.0, "min": 350.0, "max": 600.0},
            "boiler_max_K": {"unit": "开尔文", "default": 900.0, "min": 600.0, "max": 1200.0},
            "quality_factor": {"unit": "无量纲", "default": 0.85, "min": 0.5, "max": 1.0},
        },
        "outputs": ["efficiency"],
    },
    {
        "model_id": "heat_conduction",
        "model_name": "傅里叶导热",
        "category": "thermo",
        "inputs": {
            "conductivity": {"unit": "W/(m·K)", "default": 50.0, "min": 0.01, "max": 400.0},
            "area_m2": {"unit": "平方米", "default": 0.01, "min": 0.0001, "max": 10.0},
            "length_m": {"unit": "米", "default": 0.1, "min": 0.001, "max": 10.0},
            "temp_diff_max_K": {"unit": "开尔文", "default": 500.0, "min": 10.0, "max": 2000.0},
        },
        "outputs": ["heat_flow_W"],
    },
    {
        "model_id": "newton_cooling",
        "model_name": "牛顿冷却定律",
        "category": "thermo",
        "inputs": {
            "ambient_temp_C": {"unit": "摄氏度", "default": 25.0, "min": -50.0, "max": 100.0},
            "initial_temp_C": {"unit": "摄氏度", "default": 100.0, "min": -50.0, "max": 1000.0},
            "cooling_coefficient": {"unit": "1/分钟", "default": 0.05, "min": 0.001, "max": 1.0},
            "minutes": {"unit": "分钟", "default": 60.0, "min": 1.0, "max": 600.0},
        },
        "outputs": ["temperature_C"],
    },
    {
        "model_id": "stefan_boltzmann",
        "model_name": "斯特藩-玻尔兹曼辐射",
        "category": "thermo",
        "inputs": {
            "emissivity": {"unit": "无量纲", "default": 0.9, "min": 0.05, "max": 1.0},
            "area_m2": {"unit": "平方米", "default": 0.01, "min": 0.0001, "max": 100.0},
            "temp_min_K": {"unit": "开尔文", "default": 300.0, "min": 100.0, "max": 1000.0},
            "temp_max_K": {"unit": "开尔文", "default": 1500.0, "min": 500.0, "max": 3000.0},
        },
        "outputs": ["radiated_power_W"],
    },
    {
        "model_id": "entropy_change",
        "model_name": "熵变计算",
        "category": "thermo",
        "inputs": {
            "mass_kg": {"unit": "千克", "default": 1.0, "min": 0.001, "max": 10000.0},
            "specific_heat": {"unit": "J/(kg·K)", "default": 4186.0, "min": 100.0, "max": 20000.0},
            "initial_temp_K": {"unit": "开尔文", "default": 300.0, "min": 100.0, "max": 1000.0},
            "final_temp_max_K": {"unit": "开尔文", "default": 600.0, "min": 200.0, "max": 2000.0},
        },
        "outputs": ["entropy_change"],
    },
    {
        "model_id": "clausius_clapeyron",
        "model_name": "饱和蒸气压",
        "category": "thermo",
        "inputs": {
            "temp_min_C": {"unit": "摄氏度", "default": -20.0, "min": -50.0, "max": 20.0},
            "temp_max_C": {"unit": "摄氏度", "default": 60.0, "min": 20.0, "max": 150.0},
        },
        "outputs": ["vapor_pressure_Pa"],
    },
    {
        "model_id": "adiabatic_process",
        "model_name": "绝热过程",
        "category": "thermo",
        "inputs": {
            "initial_pressure_Pa": {"unit": "帕斯卡", "default": 100000.0, "min": 1000.0, "max": 10000000.0},
            "initial_volume_L": {"unit": "升", "default": 2.0, "min": 0.1, "max": 100.0},
            "final_volume_min_L": {"unit": "升", "default": 0.5, "min": 0.01, "max": 10.0},
            "final_volume_max_L": {"unit": "升", "default": 10.0, "min": 1.0, "max": 1000.0},
            "gamma_ratio": {"unit": "无量纲", "default": 1.4, "min": 1.1, "max": 1.67},
        },
        "outputs": ["final_pressure_Pa"],
    },
    {
        "model_id": "van_der_waals",
        "model_name": "范德瓦尔斯方程",
        "category": "thermo",
        "inputs": {
            "moles_mol": {"unit": "摩尔", "default": 1.0, "min": 0.01, "max": 100.0},
            "temperature_K": {"unit": "开尔文", "default": 300.0, "min": 100.0, "max": 1000.0},
            "attraction_a": {"unit": "Pa·m⁶/mol²", "default": 0.364, "min": 0.0, "max": 10.0},
            "volume_b": {"unit": "m³/mol", "default": 4.27e-5, "min": 1e-6, "max": 1e-3},
            "volume_min_m3": {"unit": "立方米", "default": 0.0001, "min": 1e-5, "max": 0.001},
            "volume_max_m3": {"unit": "立方米", "default": 0.01, "min": 0.001, "max": 1.0},
        },
        "outputs": ["pressure_Pa"],
    },
    {
        "model_id": "thermal_expansion",
        "model_name": "热膨胀",
        "category": "thermo",
        "inputs": {
            "expansion_coefficient": {"unit": "1/K", "default": 1.2e-5, "min": 1e-7, "max": 1e-3},
            "initial_length_m": {"unit": "米", "default": 1.0, "min": 0.001, "max": 1000.0},
            "temp_diff_max_K": {"unit": "开尔文", "default": 200.0, "min": 10.0, "max": 2000.0},
        },
        "outputs": ["expansion_m"],
    },
    {
        "model_id": "heat_exchanger_ntu",
        "model_name": "换热器效能",
        "category": "thermo",
        "inputs": {
            "ntu_max": {"unit": "无量纲", "default": 5.0, "min": 0.5, "max": 10.0},
        },
        "outputs": ["effectiveness"],
    },
    {
        "model_id": "exergy_efficiency",
        "model_name": "㶲损失分析",
        "category": "thermo",
        "inputs": {
            "heat_flow_W": {"unit": "瓦特", "default": 1000.0, "min": 1.0, "max": 10000000.0},
            "environment_temp_K": {"unit": "开尔文", "default": 300.0, "min": 200.0, "max": 350.0},
            "cold_temp_K": {"unit": "开尔文", "default": 350.0, "min": 300.0, "max": 500.0},
            "hot_min_K": {"unit": "开尔文", "default": 400.0, "min": 350.0, "max": 800.0},
            "hot_max_K": {"unit": "开尔文", "default": 1500.0, "min": 500.0, "max": 2500.0},
        },
        "outputs": ["exergy_destroyed_W"],
    },
    {
        "model_id": "thermal_resistance",
        "model_name": "复合平壁热阻",
        "category": "thermo",
        "inputs": {
            "heat_flow_W": {"unit": "瓦特", "default": 100.0, "min": 1.0, "max": 100000.0},
            "area_m2": {"unit": "平方米", "default": 1.0, "min": 0.01, "max": 1000.0},
            "insulation_conductivity": {"unit": "W/(m·K)", "default": 0.04, "min": 0.005, "max": 5.0},
            "base_resistance": {"unit": "K/W", "default": 0.1, "min": 0.0, "max": 10.0},
            "thickness_max_m": {"unit": "米", "default": 0.3, "min": 0.01, "max": 2.0},
        },
        "outputs": ["temp_drop_K"],
    },
    {
        "model_id": "binomial_distribution",
        "model_name": "二项分布",
        "category": "prob_stats",
        "inputs": {
            "trials": {"unit": "次", "default": 20.0, "min": 2.0, "max": 100.0},
            "probability": {"unit": "无量纲", "default": 0.5, "min": 0.01, "max": 0.99},
        },
        "outputs": ["probability"],
    },
    {
        "model_id": "poisson_distribution",
        "model_name": "泊松分布",
        "category": "prob_stats",
        "inputs": {
            "lambda_rate": {"unit": "次/单位时间", "default": 3.0, "min": 0.1, "max": 50.0},
            "k_max": {"unit": "次", "default": 15.0, "min": 5.0, "max": 100.0},
        },
        "outputs": ["probability"],
    },
    {
        "model_id": "normal_distribution",
        "model_name": "正态分布",
        "category": "prob_stats",
        "inputs": {
            "mean": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 10.0},
            "std_dev": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
            "x_min": {"unit": "无量纲", "default": -4.0, "min": -20.0, "max": 0.0},
            "x_max": {"unit": "无量纲", "default": 4.0, "min": 0.0, "max": 20.0},
        },
        "outputs": ["density"],
    },
    {
        "model_id": "exponential_distribution",
        "model_name": "指数分布",
        "category": "prob_stats",
        "inputs": {
            "lambda_rate": {"unit": "1/单位", "default": 1.0, "min": 0.1, "max": 10.0},
            "x_max": {"unit": "无量纲", "default": 5.0, "min": 0.5, "max": 50.0},
        },
        "outputs": ["density"],
    },
    {
        "model_id": "central_limit_theorem",
        "model_name": "中心极限定理",
        "category": "prob_stats",
        "inputs": {
            "n_min": {"unit": "个", "default": 2.0, "min": 2.0, "max": 20.0},
            "n_max": {"unit": "个", "default": 200.0, "min": 20.0, "max": 1000.0},
        },
        "outputs": ["std_of_means", "theory_sigma_over_sqrt_n"],
    },
    {
        "model_id": "law_of_large_numbers",
        "model_name": "大数定律",
        "category": "prob_stats",
        "inputs": {
            "population_mean": {"unit": "无量纲", "default": 0.5, "min": 0.0, "max": 1.0},
            "n_max": {"unit": "个", "default": 2000.0, "min": 100.0, "max": 20000.0},
        },
        "outputs": ["sample_mean", "population_mean"],
    },
    {
        "model_id": "confidence_interval",
        "model_name": "置信区间",
        "category": "prob_stats",
        "inputs": {
            "std_dev": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
            "z_value": {"unit": "无量纲", "default": 1.96, "min": 1.0, "max": 3.0},
            "n_min": {"unit": "个", "default": 5.0, "min": 2.0, "max": 50.0},
            "n_max": {"unit": "个", "default": 500.0, "min": 50.0, "max": 5000.0},
        },
        "outputs": ["half_width"],
    },
    {
        "model_id": "hypothesis_test",
        "model_name": "假设检验功效",
        "category": "prob_stats",
        "inputs": {
            "std_dev": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
            "sample_size": {"unit": "个", "default": 30.0, "min": 5.0, "max": 1000.0},
            "significance_level": {"unit": "无量纲", "default": 0.05, "min": 0.001, "max": 0.2},
            "effect_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 1.0},
            "effect_max": {"unit": "无量纲", "default": 1.5, "min": 0.5, "max": 5.0},
        },
        "outputs": ["power"],
    },
    {
        "model_id": "monte_carlo_pi",
        "model_name": "蒙特卡洛法求 π",
        "category": "prob_stats",
        "inputs": {
            "n_max": {"unit": "个", "default": 50000.0, "min": 1000.0, "max": 500000.0},
        },
        "outputs": ["pi_estimate", "true_pi"],
    },
    {
        "model_id": "linear_regression",
        "model_name": "一元线性回归",
        "category": "prob_stats",
        "inputs": {
            "true_slope": {"unit": "无量纲", "default": 2.0, "min": -10.0, "max": 10.0},
            "true_intercept": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
            "noise_std": {"unit": "无量纲", "default": 1.5, "min": 0.0, "max": 10.0},
            "data_points": {"unit": "个", "default": 30.0, "min": 10.0, "max": 200.0},
        },
        "outputs": ["fitted_line", "true_line"],
    },
    {
        "model_id": "correlation_coefficient",
        "model_name": "皮尔逊相关系数",
        "category": "prob_stats",
        "inputs": {
            "noise_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 1.0},
            "noise_max": {"unit": "无量纲", "default": 3.0, "min": 0.5, "max": 10.0},
            "data_points": {"unit": "个", "default": 200.0, "min": 50.0, "max": 2000.0},
        },
        "outputs": ["correlation"],
    },
    {
        "model_id": "chi_square_pdf",
        "model_name": "卡方分布",
        "category": "prob_stats",
        "inputs": {
            "degrees_of_freedom": {"unit": "自由度", "default": 5.0, "min": 1.0, "max": 50.0},
            "x_max": {"unit": "无量纲", "default": 25.0, "min": 5.0, "max": 100.0},
        },
        "outputs": ["density"],
    },
    {
        "model_id": "t_distribution",
        "model_name": "t 分布",
        "category": "prob_stats",
        "inputs": {
            "degrees_of_freedom": {"unit": "自由度", "default": 10.0, "min": 1.0, "max": 100.0},
            "x_min": {"unit": "无量纲", "default": -5.0, "min": -10.0, "max": 0.0},
            "x_max": {"unit": "无量纲", "default": 5.0, "min": 0.0, "max": 10.0},
        },
        "outputs": ["density"],
    },
    {
        "model_id": "bayes_theorem",
        "model_name": "贝叶斯定理",
        "category": "prob_stats",
        "inputs": {
            "sensitivity": {"unit": "无量纲", "default": 0.9, "min": 0.5, "max": 1.0},
            "specificity": {"unit": "无量纲", "default": 0.95, "min": 0.5, "max": 1.0},
        },
        "outputs": ["posterior"],
    },
    {
        "model_id": "random_walk",
        "model_name": "随机游走",
        "category": "prob_stats",
        "inputs": {
            "steps": {"unit": "步", "default": 500.0, "min": 50.0, "max": 5000.0},
            "walkers": {"unit": "条", "default": 300.0, "min": 10.0, "max": 1000.0},
        },
        "outputs": ["mean_displacement", "upper_2sigma", "lower_2sigma"],
    },
    {
        "model_id": "erdos_renyi_giant",
        "model_name": "ER 巨分量相变",
        "category": "network",
        "inputs": {
            "nodes": {"unit": "个", "default": 1000.0, "min": 100.0, "max": 100000.0},
            "avg_degree_min": {"unit": "无量纲", "default": 0.2, "min": 0.0, "max": 1.0},
            "avg_degree_max": {"unit": "无量纲", "default": 3.0, "min": 1.0, "max": 10.0},
        },
        "outputs": ["giant_fraction"],
    },
    {
        "model_id": "watts_strogatz",
        "model_name": "小世界网络",
        "category": "network",
        "inputs": {
            "nodes": {"unit": "个", "default": 500.0, "min": 100.0, "max": 10000.0},
            "neighbors": {"unit": "个", "default": 4.0, "min": 2.0, "max": 20.0},
            "p_min": {"unit": "无量纲", "default": 0.0001, "min": 1e-5, "max": 0.01},
            "p_max": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 1.0},
        },
        "outputs": ["clustering_norm", "path_norm"],
    },
    {
        "model_id": "barabasi_scale_free",
        "model_name": "无标度网络",
        "category": "network",
        "inputs": {
            "nodes": {"unit": "个", "default": 3000.0, "min": 500.0, "max": 20000.0},
            "new_edges": {"unit": "条", "default": 2.0, "min": 1.0, "max": 5.0},
            "k_max": {"unit": "度", "default": 30.0, "min": 10.0, "max": 100.0},
        },
        "outputs": ["fraction"],
    },
    {
        "model_id": "hub_growth",
        "model_name": "枢纽增长",
        "category": "network",
        "inputs": {
            "nodes_max": {"unit": "个", "default": 2000.0, "min": 200.0, "max": 10000.0},
            "new_edges": {"unit": "条", "default": 2.0, "min": 1.0, "max": 5.0},
        },
        "outputs": ["max_degree"],
    },
    {
        "model_id": "erdos_renyi_connectivity",
        "model_name": "ER 连通相变",
        "category": "network",
        "inputs": {
            "nodes": {"unit": "个", "default": 60.0, "min": 20.0, "max": 200.0},
            "repeats": {"unit": "次", "default": 50.0, "min": 10.0, "max": 200.0},
            "p_min": {"unit": "无量纲", "default": 0.01, "min": 0.001, "max": 0.1},
            "p_max": {"unit": "无量纲", "default": 0.2, "min": 0.05, "max": 0.5},
        },
        "outputs": ["connected_fraction"],
    },
    {
        "model_id": "sir_on_network",
        "model_name": "网络传染病 SIR",
        "category": "network",
        "inputs": {
            "nodes": {"unit": "个", "default": 500.0, "min": 100.0, "max": 5000.0},
            "avg_degree": {"unit": "无量纲", "default": 6.0, "min": 2.0, "max": 20.0},
            "beta_min": {"unit": "1/步", "default": 0.05, "min": 0.01, "max": 0.3},
            "beta_max": {"unit": "1/步", "default": 0.5, "min": 0.1, "max": 1.0},
            "recovery_rate": {"unit": "1/步", "default": 0.2, "min": 0.05, "max": 0.5},
        },
        "outputs": ["infected_fraction"],
    },
    {
        "model_id": "network_diameter",
        "model_name": "网络直径对比",
        "category": "network",
        "inputs": {
            "nodes_max": {"unit": "个", "default": 128.0, "min": 16.0, "max": 1024.0},
        },
        "outputs": ["path", "cycle", "star", "complete", "binary_tree"],
    },
    {
        "model_id": "clustering_coefficient",
        "model_name": "聚类系数",
        "category": "network",
        "inputs": {
            "neighbors": {"unit": "个", "default": 4.0, "min": 3.0, "max": 20.0},
            "p_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.1},
            "p_max": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 1.0},
        },
        "outputs": ["clustering"],
    },
    {
        "model_id": "small_world_path",
        "model_name": "小世界最短路径",
        "category": "network",
        "inputs": {
            "nodes": {"unit": "个", "default": 200.0, "min": 50.0, "max": 2000.0},
            "neighbors": {"unit": "个", "default": 4.0, "min": 2.0, "max": 10.0},
            "p_min": {"unit": "无量纲", "default": 0.0001, "min": 1e-5, "max": 0.01},
            "p_max": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 1.0},
        },
        "outputs": ["avg_path"],
    },
    {
        "model_id": "percolation_transition",
        "model_name": "渗流相变",
        "category": "network",
        "inputs": {
            "nodes": {"unit": "个", "default": 1000.0, "min": 200.0, "max": 5000.0},
            "avg_degree": {"unit": "无量纲", "default": 4.0, "min": 2.0, "max": 20.0},
        },
        "outputs": ["giant_fraction"],
    },
    {
        "model_id": "centrality_measures",
        "model_name": "中心性度量",
        "category": "network",
        "inputs": {
            "nodes": {"unit": "个", "default": 200.0, "min": 50.0, "max": 1000.0},
            "avg_degree": {"unit": "无量纲", "default": 6.0, "min": 2.0, "max": 20.0},
        },
        "outputs": ["betweenness_norm", "degree_norm"],
    },
    {
        "model_id": "community_modularity",
        "model_name": "社团模块度",
        "category": "network",
        "inputs": {
            "nodes": {"unit": "个", "default": 400.0, "min": 100.0, "max": 2000.0},
            "p_in": {"unit": "无量纲", "default": 0.05, "min": 0.01, "max": 0.2},
            "p_out_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.01},
            "p_out_max": {"unit": "无量纲", "default": 0.05, "min": 0.01, "max": 0.2},
        },
        "outputs": ["modularity"],
    },
    {
        "model_id": "network_robustness",
        "model_name": "网络鲁棒性",
        "category": "network",
        "inputs": {
            "nodes": {"unit": "个", "default": 1000.0, "min": 200.0, "max": 5000.0},
            "avg_degree": {"unit": "无量纲", "default": 4.0, "min": 2.0, "max": 20.0},
        },
        "outputs": ["random_failure", "targeted_attack"],
    },
    {
        "model_id": "six_degrees",
        "model_name": "六度分隔",
        "category": "network",
        "inputs": {
            "avg_degree": {"unit": "无量纲", "default": 6.0, "min": 2.0, "max": 50.0},
            "n_min": {"unit": "个", "default": 100.0, "min": 10.0, "max": 1000.0},
            "n_max": {"unit": "个", "default": 100000.0, "min": 10000.0, "max": 10000000.0},
        },
        "outputs": ["avg_path", "six_degrees"],
    },
    {
        "model_id": "erdos_renyi_degree",
        "model_name": "泊松度分布",
        "category": "network",
        "inputs": {
            "avg_degree": {"unit": "无量纲", "default": 6.0, "min": 0.5, "max": 30.0},
            "k_max": {"unit": "度", "default": 20.0, "min": 5.0, "max": 100.0},
        },
        "outputs": ["fraction"],
    },
    {
        "model_id": "linear_programming",
        "model_name": "线性规划",
        "category": "operations",
        "inputs": {
            "profit_x": {"unit": "元/件", "default": 30.0, "min": 1.0, "max": 100.0},
            "profit_y": {"unit": "元/件", "default": 50.0, "min": 1.0, "max": 100.0},
            "limit_x": {"unit": "件", "default": 40.0, "min": 5.0, "max": 200.0},
            "limit_y": {"unit": "件", "default": 30.0, "min": 5.0, "max": 200.0},
            "shared_min": {"unit": "件", "default": 10.0, "min": 0.0, "max": 50.0},
            "shared_max": {"unit": "件", "default": 100.0, "min": 50.0, "max": 300.0},
        },
        "outputs": ["optimal_profit"],
    },
    {
        "model_id": "transportation_problem",
        "model_name": "运输问题",
        "category": "operations",
        "inputs": {
            "supply_min": {"unit": "吨", "default": 10.0, "min": 1.0, "max": 100.0},
            "supply_max": {"unit": "吨", "default": 200.0, "min": 50.0, "max": 1000.0},
            "cost_low": {"unit": "元/吨", "default": 2.0, "min": 0.5, "max": 20.0},
            "cost_high": {"unit": "元/吨", "default": 8.0, "min": 1.0, "max": 50.0},
        },
        "outputs": ["total_cost"],
    },
    {
        "model_id": "assignment_problem",
        "model_name": "指派问题",
        "category": "operations",
        "inputs": {
            "n_min": {"unit": "个", "default": 2.0, "min": 2.0, "max": 6.0},
            "n_max": {"unit": "个", "default": 8.0, "min": 3.0, "max": 8.0},
        },
        "outputs": ["min_total_cost"],
    },
    {
        "model_id": "queueing_mm1",
        "model_name": "M/M/1 排队",
        "category": "operations",
        "inputs": {
            "service_rate": {"unit": "人/时", "default": 10.0, "min": 1.0, "max": 100.0},
            "rho_min": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 0.5},
            "rho_max": {"unit": "无量纲", "default": 0.95, "min": 0.5, "max": 0.99},
        },
        "outputs": ["avg_queue_length", "avg_wait_time"],
    },
    {
        "model_id": "queueing_mmc",
        "model_name": "M/M/c 排队",
        "category": "operations",
        "inputs": {
            "servers": {"unit": "台", "default": 3.0, "min": 1.0, "max": 20.0},
            "service_rate": {"unit": "人/时", "default": 10.0, "min": 1.0, "max": 100.0},
            "rho_min": {"unit": "无量纲", "default": 0.2, "min": 0.05, "max": 0.5},
            "rho_max": {"unit": "无量纲", "default": 0.98, "min": 0.5, "max": 0.99},
        },
        "outputs": ["waiting_probability"],
    },
    {
        "model_id": "inventory_eoq",
        "model_name": "经济订货批量",
        "category": "operations",
        "inputs": {
            "demand_min": {"unit": "件/年", "default": 100.0, "min": 10.0, "max": 1000.0},
            "demand_max": {"unit": "件/年", "default": 10000.0, "min": 1000.0, "max": 100000.0},
            "setup_cost": {"unit": "元/次", "default": 50.0, "min": 1.0, "max": 1000.0},
            "holding_cost": {"unit": "元/件·年", "default": 2.0, "min": 0.1, "max": 50.0},
        },
        "outputs": ["order_quantity", "total_cost"],
    },
    {
        "model_id": "newsvendor",
        "model_name": "报童模型",
        "category": "operations",
        "inputs": {
            "price": {"unit": "元", "default": 10.0, "min": 1.0, "max": 100.0},
            "cost": {"unit": "元", "default": 4.0, "min": 0.5, "max": 50.0},
            "salvage": {"unit": "元", "default": 2.0, "min": 0.0, "max": 20.0},
            "mean_demand": {"unit": "件", "default": 100.0, "min": 10.0, "max": 1000.0},
            "std_demand": {"unit": "件", "default": 30.0, "min": 1.0, "max": 300.0},
            "q_min": {"unit": "件", "default": 20.0, "min": 0.0, "max": 100.0},
            "q_max": {"unit": "件", "default": 220.0, "min": 100.0, "max": 1000.0},
        },
        "outputs": ["expected_profit"],
    },
    {
        "model_id": "shortest_path",
        "model_name": "最短路径",
        "category": "operations",
        "inputs": {
            "grid_min": {"unit": "格", "default": 5.0, "min": 2.0, "max": 20.0},
            "grid_max": {"unit": "格", "default": 30.0, "min": 10.0, "max": 60.0},
        },
        "outputs": ["shortest_path"],
    },
    {
        "model_id": "knapsack",
        "model_name": "背包问题",
        "category": "operations",
        "inputs": {
            "capacity_min": {"unit": "单位", "default": 5.0, "min": 1.0, "max": 30.0},
            "capacity_max": {"unit": "单位", "default": 60.0, "min": 20.0, "max": 200.0},
        },
        "outputs": ["greedy_value", "dp_optimal_value"],
    },
    {
        "model_id": "traveling_salesman",
        "model_name": "旅行商问题",
        "category": "operations",
        "inputs": {
            "cities_min": {"unit": "座", "default": 5.0, "min": 3.0, "max": 20.0},
            "cities_max": {"unit": "座", "default": 60.0, "min": 20.0, "max": 100.0},
        },
        "outputs": ["tour_length"],
    },
    {
        "model_id": "critical_path",
        "model_name": "关键路径法",
        "category": "operations",
        "inputs": {
            "sigma_min": {"unit": "天", "default": 0.1, "min": 0.01, "max": 1.0},
            "sigma_max": {"unit": "天", "default": 5.0, "min": 1.0, "max": 10.0},
        },
        "outputs": ["mean_duration", "std_duration"],
    },
    {
        "model_id": "decision_tree",
        "model_name": "决策树",
        "category": "operations",
        "inputs": {
            "investment_cost": {"unit": "元", "default": 100.0, "min": 1.0, "max": 10000.0},
            "success_gain": {"unit": "元", "default": 300.0, "min": 10.0, "max": 100000.0},
            "p_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.5},
            "p_max": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 1.0},
        },
        "outputs": ["ev_invest", "ev_wait", "optimal_ev"],
    },
    {
        "model_id": "markov_chain",
        "model_name": "马尔可夫链",
        "category": "operations",
        "inputs": {
            "retention": {"unit": "无量纲", "default": 0.9, "min": 0.1, "max": 0.99},
            "acquisition": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 0.5},
            "steps": {"unit": "月", "default": 60.0, "min": 10.0, "max": 300.0},
        },
        "outputs": ["active", "dormant", "churned"],
    },
    {
        "model_id": "forecasting_moving_avg",
        "model_name": "移动平均预测",
        "category": "operations",
        "inputs": {
            "window_min": {"unit": "期", "default": 1.0, "min": 1.0, "max": 10.0},
            "window_max": {"unit": "期", "default": 20.0, "min": 5.0, "max": 50.0},
        },
        "outputs": ["mse"],
    },
    {
        "model_id": "game_saddle",
        "model_name": "零和博弈",
        "category": "operations",
        "inputs": {
            "payoff_a": {"unit": "无量纲", "default": 3.0, "min": -10.0, "max": 10.0},
            "payoff_b": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
            "param_min": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 0.0},
            "param_max": {"unit": "无量纲", "default": 10.0, "min": 0.0, "max": 20.0},
        },
        "outputs": ["game_value", "upper", "lower"],
    },
    {
        "model_id": "reaction_rate_first",
        "model_name": "一级反应动力学",
        "category": "chemistry",
        "inputs": {
            "rate_constant": {"unit": "1/分钟", "default": 0.1, "min": 0.001, "max": 2.0},
            "initial_concentration": {"unit": "mol/L", "default": 1.0, "min": 0.01, "max": 10.0},
            "minutes": {"unit": "分钟", "default": 30.0, "min": 1.0, "max": 600.0},
        },
        "outputs": ["A_concentration", "B_concentration"],
    },
    {
        "model_id": "reaction_rate_second",
        "model_name": "二级反应动力学",
        "category": "chemistry",
        "inputs": {
            "rate_constant": {"unit": "L/(mol·min)", "default": 0.05, "min": 0.001, "max": 2.0},
            "initial_concentration": {"unit": "mol/L", "default": 1.0, "min": 0.01, "max": 10.0},
            "minutes": {"unit": "分钟", "default": 60.0, "min": 1.0, "max": 600.0},
        },
        "outputs": ["A_concentration"],
    },
    {
        "model_id": "arrhenius",
        "model_name": "阿伦尼乌斯方程",
        "category": "chemistry",
        "inputs": {
            "pre_exponential": {"unit": "1/s", "default": 1e12, "min": 1e6, "max": 1e15},
            "activation_energy": {"unit": "kJ/mol", "default": 80.0, "min": 10.0, "max": 300.0},
            "temp_min_K": {"unit": "开尔文", "default": 280.0, "min": 200.0, "max": 350.0},
            "temp_max_K": {"unit": "开尔文", "default": 400.0, "min": 350.0, "max": 800.0},
        },
        "outputs": ["rate_constant"],
    },
    {
        "model_id": "equilibrium_constant",
        "model_name": "范特霍夫平衡常数",
        "category": "chemistry",
        "inputs": {
            "k_reference": {"unit": "无量纲", "default": 1.0, "min": 0.001, "max": 1000.0},
            "enthalpy_kj": {"unit": "kJ/mol", "default": -50.0, "min": -300.0, "max": 300.0},
            "reference_temp_K": {"unit": "开尔文", "default": 298.0, "min": 250.0, "max": 400.0},
            "temp_min_K": {"unit": "开尔文", "default": 280.0, "min": 250.0, "max": 350.0},
            "temp_max_K": {"unit": "开尔文", "default": 500.0, "min": 350.0, "max": 800.0},
        },
        "outputs": ["equilibrium_constant"],
    },
    {
        "model_id": "ph_calculation",
        "model_name": "pH 计算",
        "category": "chemistry",
        "inputs": {
            "concentration_min": {"unit": "mol/L", "default": 1e-8, "min": 1e-12, "max": 1e-6},
            "concentration_max": {"unit": "mol/L", "default": 0.1, "min": 0.001, "max": 1.0},
        },
        "outputs": ["ph"],
    },
    {
        "model_id": "acid_base_titration",
        "model_name": "酸碱滴定曲线",
        "category": "chemistry",
        "inputs": {
            "acid_concentration": {"unit": "mol/L", "default": 0.1, "min": 0.001, "max": 1.0},
            "acid_volume_ml": {"unit": "毫升", "default": 25.0, "min": 1.0, "max": 100.0},
            "base_concentration": {"unit": "mol/L", "default": 0.1, "min": 0.001, "max": 1.0},
            "ka": {"unit": "无量纲", "default": 1.8e-5, "min": 1e-10, "max": 0.1},
            "titrant_max_ml": {"unit": "毫升", "default": 50.0, "min": 5.0, "max": 200.0},
        },
        "outputs": ["ph"],
    },
    {
        "model_id": "buffer_capacity",
        "model_name": "缓冲容量",
        "category": "chemistry",
        "inputs": {
            "ka": {"unit": "无量纲", "default": 1.8e-5, "min": 1e-10, "max": 0.1},
            "total_concentration": {"unit": "mol/L", "default": 0.1, "min": 0.001, "max": 1.0},
        },
        "outputs": ["capacity", "ph"],
    },
    {
        "model_id": "solubility_product",
        "model_name": "溶度积",
        "category": "chemistry",
        "inputs": {
            "ksp_min": {"unit": "无量纲", "default": 1e-12, "min": 1e-20, "max": 1e-10},
            "ksp_max": {"unit": "无量纲", "default": 1e-4, "min": 1e-8, "max": 1e-2},
        },
        "outputs": ["solubility"],
    },
    {
        "model_id": "partial_pressure",
        "model_name": "道尔顿分压定律",
        "category": "chemistry",
        "inputs": {
            "total_pressure_kPa": {"unit": "kPa", "default": 101.3, "min": 10.0, "max": 1000.0},
        },
        "outputs": ["partial_pressure"],
    },
    {
        "model_id": "lechatelier_equilibrium",
        "model_name": "勒夏特列平衡",
        "category": "chemistry",
        "inputs": {
            "equilibrium_constant": {"unit": "无量纲", "default": 10.0, "min": 0.01, "max": 1000.0},
            "b_concentration": {"unit": "mol/L", "default": 1.0, "min": 0.01, "max": 10.0},
            "a_min": {"unit": "mol/L", "default": 0.1, "min": 0.01, "max": 1.0},
            "a_max": {"unit": "mol/L", "default": 10.0, "min": 1.0, "max": 100.0},
        },
        "outputs": ["equilibrium_c", "yield"],
    },
    {
        "model_id": "electrolysis_faraday",
        "model_name": "法拉第电解定律",
        "category": "chemistry",
        "inputs": {
            "molar_mass": {"unit": "g/mol", "default": 63.5, "min": 1.0, "max": 300.0},
            "current_A": {"unit": "安培", "default": 2.0, "min": 0.1, "max": 100.0},
            "electrons": {"unit": "个", "default": 2.0, "min": 1.0, "max": 6.0},
            "hours": {"unit": "小时", "default": 10.0, "min": 0.5, "max": 100.0},
        },
        "outputs": ["deposited_mass_g"],
    },
    {
        "model_id": "nernst_equation",
        "model_name": "能斯特方程",
        "category": "chemistry",
        "inputs": {
            "standard_potential_V": {"unit": "伏特", "default": 1.1, "min": -3.0, "max": 3.0},
            "electrons": {"unit": "个", "default": 2.0, "min": 1.0, "max": 6.0},
            "temperature_C": {"unit": "摄氏度", "default": 25.0, "min": 0.0, "max": 100.0},
            "q_min": {"unit": "无量纲", "default": 0.01, "min": 0.0001, "max": 0.1},
            "q_max": {"unit": "无量纲", "default": 100.0, "min": 1.0, "max": 10000.0},
        },
        "outputs": ["potential_V"],
    },
    {
        "model_id": "michaelis_menten",
        "model_name": "米氏酶动力学",
        "category": "chemistry",
        "inputs": {
            "vmax": {"unit": "无量纲", "default": 100.0, "min": 1.0, "max": 10000.0},
            "km": {"unit": "mol/L", "default": 0.5, "min": 0.001, "max": 10.0},
            "substrate_min": {"unit": "mol/L", "default": 0.01, "min": 0.0001, "max": 0.1},
            "substrate_max": {"unit": "mol/L", "default": 10.0, "min": 0.1, "max": 100.0},
        },
        "outputs": ["rate"],
    },
    {
        "model_id": "radioactive_decay",
        "model_name": "放射性衰变",
        "category": "chemistry",
        "inputs": {
            "half_life_years": {"unit": "年", "default": 5730.0, "min": 1.0, "max": 1000000.0},
            "initial_amount": {"unit": "无量纲", "default": 100.0, "min": 1.0, "max": 1000000.0},
            "years": {"unit": "年", "default": 30000.0, "min": 100.0, "max": 10000000.0},
        },
        "outputs": ["amount"],
    },
    {
        "model_id": "combustion_enthalpy",
        "model_name": "燃烧焓",
        "category": "chemistry",
        "inputs": {
            "chain_max": {"unit": "个", "default": 10.0, "min": 2.0, "max": 30.0},
        },
        "outputs": ["combustion_enthalpy"],
    },
    {
        "model_id": "coulomb_law",
        "model_name": "库仑定律",
        "category": "electromagnetics",
        "inputs": {
            "charge1_C": {"unit": "库仑", "default": 1e-6, "min": 1e-9, "max": 0.01},
            "charge2_C": {"unit": "库仑", "default": 1e-6, "min": 1e-9, "max": 0.01},
            "distance_min_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
            "distance_max_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
        },
        "outputs": ["force_N"],
    },
    {
        "model_id": "electric_field_point",
        "model_name": "点电荷电场",
        "category": "electromagnetics",
        "inputs": {
            "charge_C": {"unit": "库仑", "default": 1e-6, "min": 1e-9, "max": 0.01},
            "distance_min_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
            "distance_max_m": {"unit": "米", "default": 2.0, "min": 0.1, "max": 10.0},
        },
        "outputs": ["field_V_m"],
    },
    {
        "model_id": "electric_potential",
        "model_name": "点电荷电势",
        "category": "electromagnetics",
        "inputs": {
            "charge_C": {"unit": "库仑", "default": 1e-6, "min": 1e-9, "max": 0.01},
            "distance_min_m": {"unit": "米", "default": 0.05, "min": 0.01, "max": 0.5},
            "distance_max_m": {"unit": "米", "default": 5.0, "min": 0.5, "max": 20.0},
        },
        "outputs": ["potential_V"],
    },
    {
        "model_id": "parallel_plate_capacitor",
        "model_name": "平行板电容",
        "category": "electromagnetics",
        "inputs": {
            "area_m2": {"unit": "平方米", "default": 0.01, "min": 0.0001, "max": 1.0},
            "relative_permittivity": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 100.0},
            "gap_min_m": {"unit": "米", "default": 0.0001, "min": 1e-5, "max": 0.001},
            "gap_max_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
        },
        "outputs": ["capacitance_F"],
    },
    {
        "model_id": "capacitor_energy",
        "model_name": "电容储能",
        "category": "electromagnetics",
        "inputs": {
            "capacitance_F": {"unit": "法拉", "default": 1e-6, "min": 1e-9, "max": 0.01},
            "voltage_max_V": {"unit": "伏特", "default": 100.0, "min": 1.0, "max": 10000.0},
        },
        "outputs": ["energy_J"],
    },
    {
        "model_id": "resistivity_ohm",
        "model_name": "电阻定律",
        "category": "electromagnetics",
        "inputs": {
            "resistivity": {"unit": "Ω·m", "default": 1.68e-8, "min": 1e-9, "max": 1e-5},
            "cross_area_m2": {"unit": "平方米", "default": 1e-6, "min": 1e-8, "max": 1e-3},
            "length_max_m": {"unit": "米", "default": 100.0, "min": 1.0, "max": 10000.0},
        },
        "outputs": ["resistance_ohm"],
    },
    {
        "model_id": "lorentz_force",
        "model_name": "洛伦兹力",
        "category": "electromagnetics",
        "inputs": {
            "charge_C": {"unit": "库仑", "default": 1.6e-19, "min": 1e-20, "max": 1e-6},
            "velocity_m_s": {"unit": "m/s", "default": 1e6, "min": 1000.0, "max": 1e8},
            "magnetic_field_T": {"unit": "特斯拉", "default": 0.5, "min": 0.01, "max": 10.0},
        },
        "outputs": ["force_N"],
    },
    {
        "model_id": "biot_savart",
        "model_name": "毕奥-萨伐尔定律",
        "category": "electromagnetics",
        "inputs": {
            "current_A": {"unit": "安培", "default": 10.0, "min": 0.1, "max": 1000.0},
            "distance_min_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
            "distance_max_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
        },
        "outputs": ["field_T"],
    },
    {
        "model_id": "solenoid_field",
        "model_name": "螺线管磁场",
        "category": "electromagnetics",
        "inputs": {
            "turns_per_meter": {"unit": "匝/米", "default": 1000.0, "min": 100.0, "max": 100000.0},
            "current_max_A": {"unit": "安培", "default": 10.0, "min": 0.1, "max": 100.0},
        },
        "outputs": ["field_T"],
    },
    {
        "model_id": "faraday_induction",
        "model_name": "法拉第电磁感应",
        "category": "electromagnetics",
        "inputs": {
            "turns": {"unit": "匝", "default": 100.0, "min": 1.0, "max": 10000.0},
            "magnetic_field_T": {"unit": "特斯拉", "default": 0.5, "min": 0.01, "max": 5.0},
            "loop_area_m2": {"unit": "平方米", "default": 0.01, "min": 0.0001, "max": 1.0},
            "angular_velocity": {"unit": "rad/s", "default": 50.0, "min": 1.0, "max": 1000.0},
            "seconds": {"unit": "秒", "default": 0.5, "min": 0.05, "max": 5.0},
        },
        "outputs": ["emf_V"],
    },
    {
        "model_id": "skin_effect",
        "model_name": "趋肤效应",
        "category": "electromagnetics",
        "inputs": {
            "conductivity": {"unit": "S/m", "default": 5.8e7, "min": 1e5, "max": 1e8},
            "freq_min_hz": {"unit": "赫兹", "default": 1000.0, "min": 10.0, "max": 10000.0},
            "freq_max_hz": {"unit": "赫兹", "default": 1e8, "min": 1e6, "max": 1e10},
        },
        "outputs": ["skin_depth_m"],
    },
    {
        "model_id": "wave_impedance",
        "model_name": "波阻抗",
        "category": "electromagnetics",
        "inputs": {
            "epsilon_min": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 10.0},
            "epsilon_max": {"unit": "无量纲", "default": 80.0, "min": 10.0, "max": 200.0},
        },
        "outputs": ["impedance_ohm"],
    },
    {
        "model_id": "transmission_wavelength",
        "model_name": "电磁波波长",
        "category": "electromagnetics",
        "inputs": {
            "freq_min_mhz": {"unit": "MHz", "default": 1.0, "min": 0.1, "max": 100.0},
            "freq_max_mhz": {"unit": "MHz", "default": 10000.0, "min": 100.0, "max": 100000.0},
        },
        "outputs": ["wavelength_m"],
    },
    {
        "model_id": "magnetic_dipole",
        "model_name": "磁偶极子",
        "category": "electromagnetics",
        "inputs": {
            "magnetic_moment": {"unit": "A·m²", "default": 1.0, "min": 0.001, "max": 1000.0},
            "distance_min_m": {"unit": "米", "default": 0.1, "min": 0.01, "max": 1.0},
            "distance_max_m": {"unit": "米", "default": 2.0, "min": 0.5, "max": 20.0},
        },
        "outputs": ["field_T"],
    },
    {
        "model_id": "hall_effect",
        "model_name": "霍尔效应",
        "category": "electromagnetics",
        "inputs": {
            "current_A": {"unit": "安培", "default": 1.0, "min": 0.01, "max": 100.0},
            "carrier_density": {"unit": "个/m³", "default": 8.5e28, "min": 1e20, "max": 1e30},
            "thickness_m": {"unit": "米", "default": 1e-3, "min": 1e-5, "max": 0.01},
            "b_max_T": {"unit": "特斯拉", "default": 2.0, "min": 0.1, "max": 20.0},
        },
        "outputs": ["hall_voltage_V"],
    },
    {
        "model_id": "snell_law",
        "model_name": "斯涅尔折射定律",
        "category": "optics",
        "inputs": {
            "n1": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 3.0},
            "n2": {"unit": "无量纲", "default": 1.5, "min": 1.0, "max": 3.0},
        },
        "outputs": ["refracted_angle_deg"],
    },
    {
        "model_id": "critical_angle",
        "model_name": "全反射临界角",
        "category": "optics",
        "inputs": {
            "n1": {"unit": "无量纲", "default": 1.5, "min": 1.2, "max": 3.0},
            "ratio_min": {"unit": "无量纲", "default": 0.2, "min": 0.05, "max": 0.5},
            "ratio_max": {"unit": "无量纲", "default": 0.95, "min": 0.5, "max": 0.99},
        },
        "outputs": ["critical_angle_deg"],
    },
    {
        "model_id": "lens_equation",
        "model_name": "薄透镜方程",
        "category": "optics",
        "inputs": {
            "focal_length_cm": {"unit": "厘米", "default": 10.0, "min": 1.0, "max": 100.0},
            "object_dist_min_cm": {"unit": "厘米", "default": 2.0, "min": 0.5, "max": 10.0},
            "object_dist_max_cm": {"unit": "厘米", "default": 100.0, "min": 10.0, "max": 500.0},
        },
        "outputs": ["image_distance_cm"],
    },
    {
        "model_id": "magnification",
        "model_name": "透镜放大率",
        "category": "optics",
        "inputs": {
            "focal_length_cm": {"unit": "厘米", "default": 10.0, "min": 1.0, "max": 100.0},
            "object_dist_min_cm": {"unit": "厘米", "default": 5.0, "min": 1.0, "max": 20.0},
            "object_dist_max_cm": {"unit": "厘米", "default": 100.0, "min": 20.0, "max": 500.0},
        },
        "outputs": ["magnification"],
    },
    {
        "model_id": "thin_film_interference",
        "model_name": "薄膜干涉",
        "category": "optics",
        "inputs": {
            "film_index": {"unit": "无量纲", "default": 1.38, "min": 1.2, "max": 2.5},
            "wavelength_nm": {"unit": "纳米", "default": 550.0, "min": 380.0, "max": 780.0},
            "thickness_max_nm": {"unit": "纳米", "default": 800.0, "min": 100.0, "max": 5000.0},
        },
        "outputs": ["reflectance"],
    },
    {
        "model_id": "single_slit_diffraction",
        "model_name": "单缝衍射",
        "category": "optics",
        "inputs": {
            "slit_width_um": {"unit": "微米", "default": 5.0, "min": 0.5, "max": 100.0},
            "wavelength_nm": {"unit": "纳米", "default": 550.0, "min": 380.0, "max": 780.0},
            "angle_max_deg": {"unit": "度", "default": 20.0, "min": 2.0, "max": 60.0},
        },
        "outputs": ["intensity"],
    },
    {
        "model_id": "diffraction_grating",
        "model_name": "衍射光栅",
        "category": "optics",
        "inputs": {
            "n_slits": {"unit": "条", "default": 10.0, "min": 2.0, "max": 100.0},
            "spacing_um": {"unit": "微米", "default": 2.0, "min": 0.5, "max": 20.0},
            "wavelength_nm": {"unit": "纳米", "default": 550.0, "min": 380.0, "max": 780.0},
            "angle_max_deg": {"unit": "度", "default": 30.0, "min": 5.0, "max": 60.0},
        },
        "outputs": ["intensity"],
    },
    {
        "model_id": "young_double_slit",
        "model_name": "杨氏双缝干涉",
        "category": "optics",
        "inputs": {
            "slit_separation_mm": {"unit": "毫米", "default": 0.5, "min": 0.1, "max": 5.0},
            "wavelength_nm": {"unit": "纳米", "default": 550.0, "min": 380.0, "max": 780.0},
            "screen_distance_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
            "position_max_cm": {"unit": "厘米", "default": 3.0, "min": 0.5, "max": 20.0},
        },
        "outputs": ["intensity"],
    },
    {
        "model_id": "brewster_angle",
        "model_name": "布儒斯特角",
        "category": "optics",
        "inputs": {
            "n1": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 2.0},
            "n2_min": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 1.5},
            "n2_max": {"unit": "无量纲", "default": 3.0, "min": 1.5, "max": 4.0},
        },
        "outputs": ["brewster_angle_deg"],
    },
    {
        "model_id": "fresnel_reflectance",
        "model_name": "菲涅尔反射",
        "category": "optics",
        "inputs": {
            "n1": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 2.0},
            "n2": {"unit": "无量纲", "default": 1.5, "min": 1.0, "max": 3.0},
        },
        "outputs": ["s_polarized", "p_polarized"],
    },
    {
        "model_id": "optical_fiber_na",
        "model_name": "光纤数值孔径",
        "category": "optics",
        "inputs": {
            "core_index": {"unit": "无量纲", "default": 1.5, "min": 1.3, "max": 2.0},
            "cladding_min": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 1.3},
            "cladding_max": {"unit": "无量纲", "default": 1.49, "min": 1.3, "max": 1.5},
        },
        "outputs": ["numerical_aperture", "acceptance_angle_deg"],
    },
    {
        "model_id": "doppler_shift_light",
        "model_name": "光的多普勒效应",
        "category": "optics",
        "inputs": {
            "wavelength_nm": {"unit": "纳米", "default": 550.0, "min": 100.0, "max": 2000.0},
            "velocity_max_km_s": {"unit": "km/s", "default": 100000.0, "min": 1000.0, "max": 250000.0},
        },
        "outputs": ["shifted_wavelength_nm"],
    },
    {
        "model_id": "planck_curve",
        "model_name": "普朗克黑体辐射",
        "category": "optics",
        "inputs": {
            "temperature_K": {"unit": "开尔文", "default": 5800.0, "min": 500.0, "max": 10000.0},
            "wavelength_min_nm": {"unit": "纳米", "default": 100.0, "min": 10.0, "max": 500.0},
            "wavelength_max_nm": {"unit": "纳米", "default": 3000.0, "min": 500.0, "max": 10000.0},
        },
        "outputs": ["spectral_radiance"],
    },
    {
        "model_id": "rayleigh_scattering",
        "model_name": "瑞利散射",
        "category": "optics",
        "inputs": {
            "wavelength_min_nm": {"unit": "纳米", "default": 380.0, "min": 100.0, "max": 500.0},
            "wavelength_max_nm": {"unit": "纳米", "default": 750.0, "min": 500.0, "max": 1000.0},
        },
        "outputs": ["relative_intensity"],
    },
    {
        "model_id": "fabry_perot",
        "model_name": "法布里-珀罗干涉",
        "category": "optics",
        "inputs": {
            "finesse_coefficient": {"unit": "无量纲", "default": 30.0, "min": 1.0, "max": 500.0},
        },
        "outputs": ["transmission"],
    },
    {
        "model_id": "sound_speed",
        "model_name": "声速计算",
        "category": "acoustics",
        "inputs": {
            "gamma_ratio": {"unit": "无量纲", "default": 1.4, "min": 1.2, "max": 1.67},
            "molar_mass": {"unit": "kg/mol", "default": 0.029, "min": 0.002, "max": 0.2},
            "temp_min_C": {"unit": "摄氏度", "default": -30.0, "min": -100.0, "max": 0.0},
            "temp_max_C": {"unit": "摄氏度", "default": 100.0, "min": 0.0, "max": 500.0},
        },
        "outputs": ["speed_m_s"],
    },
    {
        "model_id": "doppler_effect",
        "model_name": "多普勒效应",
        "category": "acoustics",
        "inputs": {
            "source_freq_hz": {"unit": "赫兹", "default": 1000.0, "min": 20.0, "max": 20000.0},
            "velocity_min_m_s": {"unit": "m/s", "default": -50.0, "min": -300.0, "max": 0.0},
            "velocity_max_m_s": {"unit": "m/s", "default": 50.0, "min": 0.0, "max": 300.0},
        },
        "outputs": ["observed_freq_hz"],
    },
    {
        "model_id": "sound_pressure_level",
        "model_name": "声压级衰减",
        "category": "acoustics",
        "inputs": {
            "sound_power_level_db": {"unit": "dB", "default": 100.0, "min": 50.0, "max": 140.0},
            "distance_min_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
            "distance_max_m": {"unit": "米", "default": 100.0, "min": 10.0, "max": 1000.0},
        },
        "outputs": ["spl_db"],
    },
    {
        "model_id": "standing_wave_tube",
        "model_name": "开口管共振",
        "category": "acoustics",
        "inputs": {
            "length_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
            "speed_m_s": {"unit": "m/s", "default": 343.0, "min": 100.0, "max": 5000.0},
            "harmonic_max": {"unit": "阶", "default": 10.0, "min": 2.0, "max": 30.0},
        },
        "outputs": ["frequency_hz"],
    },
    {
        "model_id": "organ_pipe",
        "model_name": "闭管共振",
        "category": "acoustics",
        "inputs": {
            "length_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
            "speed_m_s": {"unit": "m/s", "default": 343.0, "min": 100.0, "max": 5000.0},
            "harmonic_max": {"unit": "阶", "default": 10.0, "min": 2.0, "max": 30.0},
        },
        "outputs": ["frequency_hz"],
    },
    {
        "model_id": "string_frequency",
        "model_name": "弦振动频率",
        "category": "acoustics",
        "inputs": {
            "tension_N": {"unit": "牛顿", "default": 100.0, "min": 1.0, "max": 10000.0},
            "linear_density": {"unit": "kg/m", "default": 0.001, "min": 0.0001, "max": 0.1},
            "length_min_m": {"unit": "米", "default": 0.1, "min": 0.01, "max": 0.5},
            "length_max_m": {"unit": "米", "default": 1.0, "min": 0.5, "max": 5.0},
        },
        "outputs": ["frequency_hz"],
    },
    {
        "model_id": "wave_intensity",
        "model_name": "点声源声强",
        "category": "acoustics",
        "inputs": {
            "power_W": {"unit": "瓦特", "default": 1.0, "min": 0.001, "max": 10000.0},
            "distance_min_m": {"unit": "米", "default": 0.5, "min": 0.1, "max": 2.0},
            "distance_max_m": {"unit": "米", "default": 20.0, "min": 5.0, "max": 100.0},
        },
        "outputs": ["intensity_W_m2"],
    },
    {
        "model_id": "acoustic_impedance",
        "model_name": "声阻抗",
        "category": "acoustics",
        "inputs": {
            "density_min": {"unit": "kg/m³", "default": 1.0, "min": 0.1, "max": 100.0},
            "density_max": {"unit": "kg/m³", "default": 1500.0, "min": 100.0, "max": 20000.0},
            "speed_m_s": {"unit": "m/s", "default": 1500.0, "min": 300.0, "max": 6000.0},
        },
        "outputs": ["impedance"],
    },
    {
        "model_id": "reverberation_time",
        "model_name": "混响时间",
        "category": "acoustics",
        "inputs": {
            "room_volume_m3": {"unit": "立方米", "default": 200.0, "min": 10.0, "max": 100000.0},
            "absorption_coefficient": {"unit": "无量纲", "default": 0.2, "min": 0.01, "max": 1.0},
            "area_min_m2": {"unit": "平方米", "default": 50.0, "min": 5.0, "max": 500.0},
            "area_max_m2": {"unit": "平方米", "default": 1000.0, "min": 100.0, "max": 50000.0},
        },
        "outputs": ["reverberation_s"],
    },
    {
        "model_id": "helmholtz_resonator",
        "model_name": "亥姆霍兹共振器",
        "category": "acoustics",
        "inputs": {
            "speed_m_s": {"unit": "m/s", "default": 343.0, "min": 100.0, "max": 5000.0},
            "cavity_volume_m3": {"unit": "立方米", "default": 0.001, "min": 1e-5, "max": 0.1},
            "neck_length_m": {"unit": "米", "default": 0.05, "min": 0.001, "max": 0.5},
            "neck_area_min_m2": {"unit": "平方米", "default": 1e-5, "min": 1e-6, "max": 0.0001},
            "neck_area_max_m2": {"unit": "平方米", "default": 1e-3, "min": 0.0001, "max": 0.01},
        },
        "outputs": ["frequency_hz"],
    },
    {
        "model_id": "beat_frequency",
        "model_name": "拍频现象",
        "category": "acoustics",
        "inputs": {
            "freq1_hz": {"unit": "赫兹", "default": 100.0, "min": 10.0, "max": 1000.0},
            "freq2_hz": {"unit": "赫兹", "default": 105.0, "min": 11.0, "max": 1100.0},
            "seconds": {"unit": "秒", "default": 0.5, "min": 0.05, "max": 5.0},
        },
        "outputs": ["amplitude"],
    },
    {
        "model_id": "decibel_addition",
        "model_name": "分贝叠加",
        "category": "acoustics",
        "inputs": {
            "single_source_db": {"unit": "dB", "default": 80.0, "min": 20.0, "max": 130.0},
            "source_max": {"unit": "个", "default": 20.0, "min": 2.0, "max": 100.0},
        },
        "outputs": ["total_db"],
    },
    {
        "model_id": "threshold_of_hearing",
        "model_name": "人耳听阈曲线",
        "category": "acoustics",
        "inputs": {
            "freq_min_hz": {"unit": "赫兹", "default": 20.0, "min": 20.0, "max": 100.0},
            "freq_max_hz": {"unit": "赫兹", "default": 20000.0, "min": 5000.0, "max": 20000.0},
        },
        "outputs": ["threshold_db"],
    },
    {
        "model_id": "air_attenuation",
        "model_name": "空气声衰减",
        "category": "acoustics",
        "inputs": {
            "humidity_percent": {"unit": "%", "default": 50.0, "min": 0.0, "max": 100.0},
            "freq_min_hz": {"unit": "赫兹", "default": 100.0, "min": 20.0, "max": 1000.0},
            "freq_max_hz": {"unit": "赫兹", "default": 10000.0, "min": 1000.0, "max": 20000.0},
        },
        "outputs": ["attenuation_db_m"],
    },
    {
        "model_id": "sonar_echo",
        "model_name": "声呐测距",
        "category": "acoustics",
        "inputs": {
            "speed_m_s": {"unit": "m/s", "default": 1500.0, "min": 1000.0, "max": 6000.0},
            "time_max_s": {"unit": "秒", "default": 2.0, "min": 0.1, "max": 60.0},
        },
        "outputs": ["distance_m"],
    },
    {
        "model_id": "hooke_law",
        "model_name": "胡克定律",
        "category": "structural",
        "inputs": {
            "youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
            "strain_max": {"unit": "无量纲", "default": 0.005, "min": 0.0001, "max": 0.05},
        },
        "outputs": ["stress_MPa"],
    },
    {
        "model_id": "axial_deformation",
        "model_name": "轴向拉压变形",
        "category": "structural",
        "inputs": {
            "length_m": {"unit": "米", "default": 2.0, "min": 0.1, "max": 100.0},
            "area_m2": {"unit": "平方米", "default": 1e-4, "min": 1e-6, "max": 0.01},
            "youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
            "load_max_kN": {"unit": "kN", "default": 100.0, "min": 1.0, "max": 10000.0},
        },
        "outputs": ["deformation_mm"],
    },
    {
        "model_id": "beam_bending",
        "model_name": "简支梁挠度",
        "category": "structural",
        "inputs": {
            "length_m": {"unit": "米", "default": 4.0, "min": 0.5, "max": 50.0},
            "inertia_m4": {"unit": "m⁴", "default": 1e-5, "min": 1e-8, "max": 0.001},
            "youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
            "load_max_kN": {"unit": "kN", "default": 50.0, "min": 1.0, "max": 10000.0},
        },
        "outputs": ["deflection_mm"],
    },
    {
        "model_id": "cantilever_deflection",
        "model_name": "悬臂梁挠度",
        "category": "structural",
        "inputs": {
            "distributed_load_N_m": {"unit": "N/m", "default": 1000.0, "min": 10.0, "max": 100000.0},
            "inertia_m4": {"unit": "m⁴", "default": 1e-5, "min": 1e-8, "max": 0.001},
            "youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
            "length_max_m": {"unit": "米", "default": 5.0, "min": 1.0, "max": 30.0},
        },
        "outputs": ["deflection_mm"],
    },
    {
        "model_id": "buckling_euler",
        "model_name": "欧拉压杆屈曲",
        "category": "structural",
        "inputs": {
            "inertia_m4": {"unit": "m⁴", "default": 1e-6, "min": 1e-9, "max": 0.001},
            "youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
            "k_factor": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 2.0},
            "length_max_m": {"unit": "米", "default": 5.0, "min": 1.0, "max": 30.0},
        },
        "outputs": ["critical_load_kN"],
    },
    {
        "model_id": "shear_stress",
        "model_name": "平均剪应力",
        "category": "structural",
        "inputs": {
            "area_m2": {"unit": "平方米", "default": 1e-3, "min": 1e-5, "max": 0.1},
            "shear_max_kN": {"unit": "kN", "default": 100.0, "min": 1.0, "max": 10000.0},
        },
        "outputs": ["shear_stress_MPa"],
    },
    {
        "model_id": "torsion_shaft",
        "model_name": "圆轴扭转",
        "category": "structural",
        "inputs": {
            "length_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
            "polar_inertia_m4": {"unit": "m⁴", "default": 1e-6, "min": 1e-9, "max": 0.001},
            "shear_modulus_GPa": {"unit": "GPa", "default": 80.0, "min": 10.0, "max": 300.0},
            "torque_max_kNm": {"unit": "kN·m", "default": 20.0, "min": 0.1, "max": 1000.0},
        },
        "outputs": ["twist_angle_deg"],
    },
    {
        "model_id": "bending_stress",
        "model_name": "弯曲正应力",
        "category": "structural",
        "inputs": {
            "distance_to_neutral_m": {"unit": "米", "default": 0.05, "min": 0.001, "max": 1.0},
            "inertia_m4": {"unit": "m⁴", "default": 1e-5, "min": 1e-8, "max": 0.001},
            "moment_max_kNm": {"unit": "kN·m", "default": 100.0, "min": 1.0, "max": 10000.0},
        },
        "outputs": ["bending_stress_MPa"],
    },
    {
        "model_id": "mohr_circle",
        "model_name": "莫尔圆",
        "category": "structural",
        "inputs": {
            "sigma_x_MPa": {"unit": "MPa", "default": 80.0, "min": -500.0, "max": 500.0},
            "sigma_y_MPa": {"unit": "MPa", "default": 20.0, "min": -500.0, "max": 500.0},
            "tau_xy_MPa": {"unit": "MPa", "default": 30.0, "min": -500.0, "max": 500.0},
        },
        "outputs": ["sigma_MPa", "tau_MPa"],
    },
    {
        "model_id": "pressure_vessel",
        "model_name": "薄壁压力容器",
        "category": "structural",
        "inputs": {
            "radius_m": {"unit": "米", "default": 0.5, "min": 0.05, "max": 5.0},
            "thickness_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
            "pressure_max_MPa": {"unit": "MPa", "default": 5.0, "min": 0.1, "max": 100.0},
        },
        "outputs": ["hoop_stress_MPa", "axial_stress_MPa"],
    },
    {
        "model_id": "spring_energy",
        "model_name": "弹簧弹性势能",
        "category": "structural",
        "inputs": {
            "spring_constant": {"unit": "N/m", "default": 1000.0, "min": 1.0, "max": 1000000.0},
            "displacement_max_m": {"unit": "米", "default": 0.1, "min": 0.001, "max": 1.0},
        },
        "outputs": ["energy_J"],
    },
    {
        "model_id": "natural_frequency",
        "model_name": "固有频率",
        "category": "structural",
        "inputs": {
            "spring_constant": {"unit": "N/m", "default": 10000.0, "min": 10.0, "max": 10000000.0},
            "mass_min_kg": {"unit": "千克", "default": 1.0, "min": 0.01, "max": 10.0},
            "mass_max_kg": {"unit": "千克", "default": 100.0, "min": 10.0, "max": 10000.0},
        },
        "outputs": ["frequency_hz"],
    },
    {
        "model_id": "thermal_stress",
        "model_name": "热应力",
        "category": "structural",
        "inputs": {
            "youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
            "expansion_coefficient": {"unit": "1/K", "default": 1.2e-5, "min": 1e-7, "max": 1e-3},
            "temp_diff_max_K": {"unit": "开尔文", "default": 100.0, "min": 5.0, "max": 1000.0},
        },
        "outputs": ["stress_MPa"],
    },
    {
        "model_id": "fatigue_sn_curve",
        "model_name": "疲劳 S-N 曲线",
        "category": "structural",
        "inputs": {
            "c_constant": {"unit": "无量纲", "default": 1e12, "min": 1e8, "max": 1e16},
            "m_exponent": {"unit": "无量纲", "default": 3.0, "min": 1.0, "max": 10.0},
            "stress_min_MPa": {"unit": "MPa", "default": 50.0, "min": 10.0, "max": 200.0},
            "stress_max_MPa": {"unit": "MPa", "default": 400.0, "min": 100.0, "max": 1000.0},
        },
        "outputs": ["cycles_to_failure"],
    },
    {
        "model_id": "von_mises_yield",
        "model_name": "冯·米塞斯屈服",
        "category": "structural",
        "inputs": {
            "sigma1_MPa": {"unit": "MPa", "default": 200.0, "min": -500.0, "max": 500.0},
            "sigma2_min_MPa": {"unit": "MPa", "default": -200.0, "min": -500.0, "max": 0.0},
            "sigma2_max_MPa": {"unit": "MPa", "default": 200.0, "min": 0.0, "max": 500.0},
            "yield_strength_MPa": {"unit": "MPa", "default": 250.0, "min": 50.0, "max": 2000.0},
        },
        "outputs": ["von_mises_MPa", "yield_line"],
    },
    {
        "model_id": "mixture_density",
        "model_name": "混合密度",
        "category": "materials",
        "inputs": {
            "density1": {"unit": "kg/m³", "default": 8000.0, "min": 100.0, "max": 20000.0},
            "density2": {"unit": "kg/m³", "default": 2700.0, "min": 100.0, "max": 20000.0},
        },
        "outputs": ["density"],
    },
    {
        "model_id": "composite_modulus",
        "model_name": "复合材料模量",
        "category": "materials",
        "inputs": {
            "matrix_modulus_GPa": {"unit": "GPa", "default": 3.0, "min": 0.5, "max": 100.0},
            "fiber_modulus_GPa": {"unit": "GPa", "default": 230.0, "min": 50.0, "max": 500.0},
        },
        "outputs": ["upper_bound_GPa", "lower_bound_GPa"],
    },
    {
        "model_id": "hall_petch",
        "model_name": "霍尔-佩奇效应",
        "category": "materials",
        "inputs": {
            "sigma0_MPa": {"unit": "MPa", "default": 50.0, "min": 10.0, "max": 500.0},
            "k_constant": {"unit": "MPa·√m", "default": 0.5, "min": 0.05, "max": 2.0},
            "grain_min_um": {"unit": "微米", "default": 0.1, "min": 0.01, "max": 1.0},
            "grain_max_um": {"unit": "微米", "default": 100.0, "min": 1.0, "max": 1000.0},
        },
        "outputs": ["yield_strength_MPa"],
    },
    {
        "model_id": "fick_diffusion",
        "model_name": "菲克扩散",
        "category": "materials",
        "inputs": {
            "surface_concentration": {"unit": "mol/m³", "default": 1.0, "min": 0.1, "max": 100.0},
            "diffusivity": {"unit": "m²/s", "default": 1e-11, "min": 1e-15, "max": 1e-8},
            "time_s": {"unit": "秒", "default": 3600.0, "min": 1.0, "max": 1000000.0},
            "x_max_mm": {"unit": "毫米", "default": 2.0, "min": 0.1, "max": 50.0},
        },
        "outputs": ["concentration"],
    },
    {
        "model_id": "gibbs_phase_rule",
        "model_name": "吉布斯相律",
        "category": "materials",
        "inputs": {
            "components": {"unit": "个", "default": 2.0, "min": 1.0, "max": 10.0},
            "phases_max": {"unit": "个", "default": 5.0, "min": 2.0, "max": 10.0},
        },
        "outputs": ["degrees_of_freedom"],
    },
    {
        "model_id": "lever_rule",
        "model_name": "杠杆定律",
        "category": "materials",
        "inputs": {
            "alpha_composition": {"unit": "%", "default": 10.0, "min": 0.0, "max": 50.0},
            "beta_composition": {"unit": "%", "default": 90.0, "min": 50.0, "max": 100.0},
        },
        "outputs": ["alpha_fraction", "beta_fraction"],
    },
    {
        "model_id": "crystal_density",
        "model_name": "晶体密度",
        "category": "materials",
        "inputs": {
            "atoms_per_cell": {"unit": "个", "default": 4.0, "min": 1.0, "max": 16.0},
            "cell_volume_m3": {"unit": "m³", "default": 6.6e-29, "min": 1e-30, "max": 1e-27},
            "molar_mass_min": {"unit": "g/mol", "default": 20.0, "min": 1.0, "max": 100.0},
            "molar_mass_max": {"unit": "g/mol", "default": 200.0, "min": 100.0, "max": 500.0},
        },
        "outputs": ["density"],
    },
    {
        "model_id": "thermal_diffusivity",
        "model_name": "热扩散率",
        "category": "materials",
        "inputs": {
            "density": {"unit": "kg/m³", "default": 7800.0, "min": 100.0, "max": 20000.0},
            "specific_heat": {"unit": "J/(kg·K)", "default": 450.0, "min": 100.0, "max": 5000.0},
            "conductivity_max": {"unit": "W/(m·K)", "default": 400.0, "min": 1.0, "max": 1000.0},
        },
        "outputs": ["diffusivity"],
    },
    {
        "model_id": "creep_rate",
        "model_name": "蠕变速率",
        "category": "materials",
        "inputs": {
            "a_constant": {"unit": "无量纲", "default": 1e-12, "min": 1e-20, "max": 1e-6},
            "n_exponent": {"unit": "无量纲", "default": 5.0, "min": 1.0, "max": 10.0},
            "activation_energy_kj": {"unit": "kJ/mol", "default": 300.0, "min": 50.0, "max": 500.0},
            "temperature_K": {"unit": "开尔文", "default": 1000.0, "min": 300.0, "max": 2000.0},
            "stress_min_MPa": {"unit": "MPa", "default": 10.0, "min": 1.0, "max": 100.0},
            "stress_max_MPa": {"unit": "MPa", "default": 200.0, "min": 100.0, "max": 1000.0},
        },
        "outputs": ["creep_rate"],
    },
    {
        "model_id": "ductile_brittle",
        "model_name": "韧脆转变",
        "category": "materials",
        "inputs": {
            "upper_shelf_J": {"unit": "焦耳", "default": 200.0, "min": 10.0, "max": 500.0},
            "lower_shelf_J": {"unit": "焦耳", "default": 20.0, "min": 0.0, "max": 100.0},
            "transition_temp_C": {"unit": "摄氏度", "default": 0.0, "min": -100.0, "max": 100.0},
            "transition_width_C": {"unit": "摄氏度", "default": 20.0, "min": 1.0, "max": 100.0},
            "temp_min_C": {"unit": "摄氏度", "default": -100.0, "min": -200.0, "max": 0.0},
            "temp_max_C": {"unit": "摄氏度", "default": 100.0, "min": 0.0, "max": 300.0},
        },
        "outputs": ["impact_energy_J"],
    },
    {
        "model_id": "oxidation_growth",
        "model_name": "氧化膜生长",
        "category": "materials",
        "inputs": {
            "parabolic_constant": {"unit": "m²/s", "default": 1e-13, "min": 1e-17, "max": 1e-10},
            "hours": {"unit": "小时", "default": 100.0, "min": 1.0, "max": 10000.0},
        },
        "outputs": ["thickness_um"],
    },
    {
        "model_id": "intrinsic_carrier",
        "model_name": "本征载流子浓度",
        "category": "materials",
        "inputs": {
            "bandgap_eV": {"unit": "电子伏特", "default": 1.12, "min": 0.1, "max": 5.0},
            "temp_min_K": {"unit": "开尔文", "default": 200.0, "min": 100.0, "max": 300.0},
            "temp_max_K": {"unit": "开尔文", "default": 600.0, "min": 300.0, "max": 1000.0},
        },
        "outputs": ["carrier_concentration"],
    },
    {
        "model_id": "avrami_transformation",
        "model_name": "阿夫拉米相变",
        "category": "materials",
        "inputs": {
            "rate_constant": {"unit": "无量纲", "default": 0.01, "min": 0.0001, "max": 1.0},
            "n_exponent": {"unit": "无量纲", "default": 3.0, "min": 0.5, "max": 5.0},
            "minutes": {"unit": "分钟", "default": 60.0, "min": 1.0, "max": 1000.0},
        },
        "outputs": ["fraction_transformed"],
    },
    {
        "model_id": "grain_growth",
        "model_name": "晶粒长大",
        "category": "materials",
        "inputs": {
            "initial_grain_um": {"unit": "微米", "default": 10.0, "min": 1.0, "max": 100.0},
            "growth_constant": {"unit": "μm²/h", "default": 0.5, "min": 0.01, "max": 100.0},
            "hours": {"unit": "小时", "default": 100.0, "min": 1.0, "max": 10000.0},
        },
        "outputs": ["grain_size_um"],
    },
    {
        "model_id": "specific_strength",
        "model_name": "比强度",
        "category": "materials",
        "inputs": {
            "density": {"unit": "kg/m³", "default": 4500.0, "min": 100.0, "max": 20000.0},
            "strength_min_MPa": {"unit": "MPa", "default": 200.0, "min": 50.0, "max": 500.0},
            "strength_max_MPa": {"unit": "MPa", "default": 2000.0, "min": 500.0, "max": 5000.0},
        },
        "outputs": ["specific_strength"],
    },
    {
        "model_id": "step_response_first",
        "model_name": "一阶阶跃响应",
        "category": "control",
        "inputs": {
            "gain": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
            "time_constant": {"unit": "秒", "default": 2.0, "min": 0.1, "max": 50.0},
            "seconds": {"unit": "秒", "default": 20.0, "min": 1.0, "max": 200.0},
        },
        "outputs": ["output", "reference"],
    },
    {
        "model_id": "impulse_response_first",
        "model_name": "一阶脉冲响应",
        "category": "control",
        "inputs": {
            "gain": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
            "time_constant": {"unit": "秒", "default": 2.0, "min": 0.1, "max": 50.0},
            "seconds": {"unit": "秒", "default": 15.0, "min": 1.0, "max": 200.0},
        },
        "outputs": ["output"],
    },
    {
        "model_id": "step_response_second",
        "model_name": "二阶阶跃响应",
        "category": "control",
        "inputs": {
            "natural_freq": {"unit": "rad/s", "default": 2.0, "min": 0.1, "max": 20.0},
            "damping_ratio": {"unit": "无量纲", "default": 0.3, "min": 0.01, "max": 1.0},
            "seconds": {"unit": "秒", "default": 15.0, "min": 1.0, "max": 100.0},
        },
        "outputs": ["output", "reference"],
    },
    {
        "model_id": "overshoot_vs_damping",
        "model_name": "超调量与阻尼比",
        "category": "control",
        "inputs": {
            "zeta_min": {"unit": "无量纲", "default": 0.05, "min": 0.01, "max": 0.5},
            "zeta_max": {"unit": "无量纲", "default": 0.95, "min": 0.5, "max": 0.99},
        },
        "outputs": ["overshoot_percent"],
    },
    {
        "model_id": "pid_controller",
        "model_name": "PID 控制",
        "category": "control",
        "inputs": {
            "kp": {"unit": "无量纲", "default": 3.0, "min": 0.0, "max": 50.0},
            "ki": {"unit": "1/s", "default": 0.5, "min": 0.0, "max": 20.0},
            "kd": {"unit": "s", "default": 1.0, "min": 0.0, "max": 20.0},
            "plant_tau": {"unit": "秒", "default": 2.0, "min": 0.1, "max": 50.0},
            "plant_gain": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
            "seconds": {"unit": "秒", "default": 30.0, "min": 5.0, "max": 200.0},
        },
        "outputs": ["output", "reference"],
    },
    {
        "model_id": "root_locus",
        "model_name": "根轨迹",
        "category": "control",
        "inputs": {
            "pole_a": {"unit": "1/s", "default": 4.0, "min": 0.5, "max": 20.0},
            "gain_max": {"unit": "无量纲", "default": 20.0, "min": 1.0, "max": 100.0},
        },
        "outputs": ["pole1_real", "pole1_imag", "pole2_real"],
    },
    {
        "model_id": "bode_first",
        "model_name": "一阶伯德图",
        "category": "control",
        "inputs": {
            "time_constant": {"unit": "秒", "default": 1.0, "min": 0.01, "max": 100.0},
            "w_min": {"unit": "rad/s", "default": 0.01, "min": 0.001, "max": 0.1},
            "w_max": {"unit": "rad/s", "default": 100.0, "min": 10.0, "max": 10000.0},
        },
        "outputs": ["magnitude_db", "phase_deg"],
    },
    {
        "model_id": "bode_second",
        "model_name": "二阶幅频特性",
        "category": "control",
        "inputs": {
            "natural_freq": {"unit": "rad/s", "default": 2.0, "min": 0.1, "max": 20.0},
            "damping_ratio": {"unit": "无量纲", "default": 0.2, "min": 0.01, "max": 1.0},
            "w_min": {"unit": "rad/s", "default": 0.05, "min": 0.01, "max": 0.5},
            "w_max": {"unit": "rad/s", "default": 20.0, "min": 1.0, "max": 200.0},
        },
        "outputs": ["magnitude"],
    },
    {
        "model_id": "nyquist_plot",
        "model_name": "奈奎斯特图",
        "category": "control",
        "inputs": {
            "w_min": {"unit": "rad/s", "default": 0.05, "min": 0.01, "max": 0.5},
            "w_max": {"unit": "rad/s", "default": 50.0, "min": 5.0, "max": 500.0},
        },
        "outputs": ["real", "imag"],
    },
    {
        "model_id": "stability_margin",
        "model_name": "稳定裕度",
        "category": "control",
        "inputs": {
            "gain_min": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 2.0},
            "gain_max": {"unit": "无量纲", "default": 10.0, "min": 2.0, "max": 50.0},
        },
        "outputs": ["phase_margin_deg", "crossover_freq"],
    },
    {
        "model_id": "lead_compensator",
        "model_name": "超前校正",
        "category": "control",
        "inputs": {
            "alpha_min": {"unit": "无量纲", "default": 1.1, "min": 1.01, "max": 5.0},
            "alpha_max": {"unit": "无量纲", "default": 50.0, "min": 5.0, "max": 200.0},
        },
        "outputs": ["max_phase_deg"],
    },
    {
        "model_id": "state_space_sim",
        "model_name": "状态空间仿真",
        "category": "control",
        "inputs": {
            "x1_initial": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
            "x2_initial": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 10.0},
            "a11": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 10.0},
            "a12": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
            "a21": {"unit": "无量纲", "default": -4.0, "min": -20.0, "max": 20.0},
            "a22": {"unit": "无量纲", "default": -0.6, "min": -10.0, "max": 10.0},
            "seconds": {"unit": "秒", "default": 10.0, "min": 1.0, "max": 100.0},
        },
        "outputs": ["x1", "x2"],
    },
    {
        "model_id": "lqr_control",
        "model_name": "LQR 最优控制",
        "category": "control",
        "inputs": {
            "q_weight": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 100.0},
            "r_weight": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 100.0},
            "x1_initial": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
            "seconds": {"unit": "秒", "default": 8.0, "min": 1.0, "max": 100.0},
        },
        "outputs": ["position", "velocity"],
    },
    {
        "model_id": "observer_estimation",
        "model_name": "龙伯格观测器",
        "category": "control",
        "inputs": {
            "observer_gain": {"unit": "1/s", "default": 3.0, "min": 0.1, "max": 50.0},
            "true_state": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
            "estimated_state": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 10.0},
            "seconds": {"unit": "秒", "default": 5.0, "min": 1.0, "max": 50.0},
        },
        "outputs": ["true_state", "estimated_state"],
    },
    {
        "model_id": "integral_windup",
        "model_name": "积分饱和",
        "category": "control",
        "inputs": {
            "kp": {"unit": "无量纲", "default": 2.0, "min": 0.1, "max": 50.0},
            "ki": {"unit": "1/s", "default": 1.0, "min": 0.1, "max": 20.0},
            "actuator_limit": {"unit": "无量纲", "default": 1.5, "min": 0.5, "max": 10.0},
            "seconds": {"unit": "秒", "default": 20.0, "min": 5.0, "max": 200.0},
        },
        "outputs": ["with_windup", "anti_windup"],
    },
    {
        "model_id": "sine_waveform",
        "model_name": "正弦波形",
        "category": "signal",
        "inputs": {
            "amplitude": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
            "freq_hz": {"unit": "赫兹", "default": 2.0, "min": 0.1, "max": 100.0},
            "phase_deg": {"unit": "度", "default": 0.0, "min": -180.0, "max": 180.0},
            "seconds": {"unit": "秒", "default": 1.0, "min": 0.1, "max": 10.0},
        },
        "outputs": ["amplitude"],
    },
    {
        "model_id": "fourier_square_wave",
        "model_name": "傅里叶合成方波",
        "category": "signal",
        "inputs": {
            "harmonics": {"unit": "个", "default": 10.0, "min": 1.0, "max": 50.0},
        },
        "outputs": ["waveform"],
    },
    {
        "model_id": "fft_spectrum",
        "model_name": "FFT 频谱",
        "category": "signal",
        "inputs": {
            "freq1_hz": {"unit": "赫兹", "default": 5.0, "min": 0.5, "max": 40.0},
            "freq2_hz": {"unit": "赫兹", "default": 20.0, "min": 1.0, "max": 49.0},
        },
        "outputs": ["magnitude"],
    },
    {
        "model_id": "amplitude_modulation",
        "model_name": "幅度调制",
        "category": "signal",
        "inputs": {
            "carrier_hz": {"unit": "赫兹", "default": 20.0, "min": 5.0, "max": 100.0},
            "message_hz": {"unit": "赫兹", "default": 2.0, "min": 0.1, "max": 10.0},
            "modulation_index": {"unit": "无量纲", "default": 0.8, "min": 0.0, "max": 1.5},
            "seconds": {"unit": "秒", "default": 1.0, "min": 0.1, "max": 10.0},
        },
        "outputs": ["am_signal", "envelope"],
    },
    {
        "model_id": "frequency_modulation",
        "model_name": "频率调制",
        "category": "signal",
        "inputs": {
            "carrier_hz": {"unit": "赫兹", "default": 10.0, "min": 1.0, "max": 100.0},
            "message_hz": {"unit": "赫兹", "default": 1.0, "min": 0.1, "max": 10.0},
            "modulation_index": {"unit": "无量纲", "default": 5.0, "min": 0.1, "max": 20.0},
            "seconds": {"unit": "秒", "default": 1.0, "min": 0.1, "max": 10.0},
        },
        "outputs": ["fm_signal"],
    },
    {
        "model_id": "sampling_theorem",
        "model_name": "采样定理与混叠",
        "category": "signal",
        "inputs": {
            "sampling_rate_hz": {"unit": "赫兹", "default": 100.0, "min": 20.0, "max": 1000.0},
            "signal_min_hz": {"unit": "赫兹", "default": 5.0, "min": 1.0, "max": 50.0},
            "signal_max_hz": {"unit": "赫兹", "default": 150.0, "min": 50.0, "max": 1000.0},
        },
        "outputs": ["observed_freq_hz", "nyquist"],
    },
    {
        "model_id": "butterworth_filter",
        "model_name": "巴特沃斯滤波",
        "category": "signal",
        "inputs": {
            "cutoff_hz": {"unit": "赫兹", "default": 10.0, "min": 1.0, "max": 500.0},
            "order": {"unit": "阶", "default": 4.0, "min": 1.0, "max": 10.0},
            "freq_min_hz": {"unit": "赫兹", "default": 0.1, "min": 0.01, "max": 10.0},
            "freq_max_hz": {"unit": "赫兹", "default": 1000.0, "min": 100.0, "max": 10000.0},
        },
        "outputs": ["magnitude"],
    },
    {
        "model_id": "convolution_demo",
        "model_name": "卷积演示",
        "category": "signal",
        "inputs": {
            "pulse_width": {"unit": "无量纲", "default": 20.0, "min": 5.0, "max": 80.0},
        },
        "outputs": ["rect", "triangle"],
    },
    {
        "model_id": "window_functions",
        "model_name": "窗函数",
        "category": "signal",
        "inputs": {},
        "outputs": ["rect", "hann", "hamming"],
    },
    {
        "model_id": "cross_correlation",
        "model_name": "互相关",
        "category": "signal",
        "inputs": {
            "delay_samples": {"unit": "点", "default": 20.0, "min": 1.0, "max": 90.0},
        },
        "outputs": ["correlation"],
    },
    {
        "model_id": "moving_average_fir",
        "model_name": "滑动平均滤波",
        "category": "signal",
        "inputs": {
            "window_size": {"unit": "点", "default": 9.0, "min": 3.0, "max": 50.0},
        },
        "outputs": ["raw", "filtered"],
    },
    {
        "model_id": "short_time_energy",
        "model_name": "短时能量",
        "category": "signal",
        "inputs": {
            "seconds": {"unit": "秒", "default": 2.0, "min": 0.5, "max": 10.0},
        },
        "outputs": ["energy"],
    },
    {
        "model_id": "noise_filtering",
        "model_name": "滤波降噪",
        "category": "signal",
        "inputs": {},
        "outputs": ["output_snr_db"],
    },
    {
        "model_id": "dft_basics",
        "model_name": "DFT 基础",
        "category": "signal",
        "inputs": {
            "freq_hz": {"unit": "赫兹", "default": 8.0, "min": 0.5, "max": 30.0},
        },
        "outputs": ["magnitude"],
    },
    {
        "model_id": "nyquist_alias",
        "model_name": "奈奎斯特混叠",
        "category": "signal",
        "inputs": {
            "sampling_rate_hz": {"unit": "kHz", "default": 44.1, "min": 8.0, "max": 96.0},
            "signal_min_hz": {"unit": "kHz", "default": 1.0, "min": 0.5, "max": 10.0},
            "signal_max_hz": {"unit": "kHz", "default": 80.0, "min": 20.0, "max": 200.0},
        },
        "outputs": ["alias_freq_hz"],
    },
    {
        "model_id": "quantization_noise",
        "model_name": "量化噪声",
        "category": "signal",
        "inputs": {
            "bits_max": {"unit": "位", "default": 24.0, "min": 4.0, "max": 32.0},
        },
        "outputs": ["snr_db"],
    },
    {
        "model_id": "photoelectric_effect",
        "model_name": "光电效应",
        "category": "quantum",
        "inputs": {
            "work_function_eV": {"unit": "eV", "default": 2.3, "min": 0.5, "max": 6.0},
            "freq_min_hz": {"unit": "Hz", "default": 1e14, "min": 1e13, "max": 5e14},
            "freq_max_hz": {"unit": "Hz", "default": 1e15, "min": 5e14, "max": 2e15},
        },
        "outputs": ["kinetic_energy_eV"],
    },
    {
        "model_id": "de_broglie_wavelength",
        "model_name": "德布罗意波长",
        "category": "quantum",
        "inputs": {
            "mass_kg": {"unit": "kg", "default": 9.11e-31, "min": 1e-34, "max": 1e-24},
            "velocity_min_m_s": {"unit": "m/s", "default": 1000.0, "min": 100.0, "max": 10000.0},
            "velocity_max_m_s": {"unit": "m/s", "default": 1000000.0, "min": 10000.0, "max": 10000000.0},
        },
        "outputs": ["wavelength_m"],
    },
    {
        "model_id": "uncertainty_principle",
        "model_name": "不确定性原理",
        "category": "quantum",
        "inputs": {
            "dp_min": {"unit": "kg·m/s", "default": 1e-27, "min": 1e-30, "max": 1e-25},
            "dp_max": {"unit": "kg·m/s", "default": 1e-22, "min": 1e-25, "max": 1e-19},
        },
        "outputs": ["dx_min"],
    },
    {
        "model_id": "particle_in_box",
        "model_name": "无限深势阱",
        "category": "quantum",
        "inputs": {
            "mass_kg": {"unit": "kg", "default": 9.11e-31, "min": 1e-34, "max": 1e-24},
            "length_nm": {"unit": "纳米", "default": 0.5, "min": 0.1, "max": 10.0},
            "level_max": {"unit": "个", "default": 10.0, "min": 2.0, "max": 50.0},
        },
        "outputs": ["energy_eV"],
    },
    {
        "model_id": "hydrogen_spectrum",
        "model_name": "氢原子光谱",
        "category": "quantum",
        "inputs": {
            "level_max": {"unit": "个", "default": 15.0, "min": 5.0, "max": 50.0},
        },
        "outputs": ["wavelength_nm"],
    },
    {
        "model_id": "wien_displacement",
        "model_name": "维恩位移定律",
        "category": "quantum",
        "inputs": {
            "temp_min_K": {"unit": "K", "default": 500.0, "min": 100.0, "max": 2000.0},
            "temp_max_K": {"unit": "K", "default": 10000.0, "min": 2000.0, "max": 50000.0},
        },
        "outputs": ["peak_wavelength_nm"],
    },
    {
        "model_id": "quantum_tunneling",
        "model_name": "量子隧穿",
        "category": "quantum",
        "inputs": {
            "particle_energy_eV": {"unit": "eV", "default": 1.0, "min": 0.1, "max": 10.0},
            "barrier_height_eV": {"unit": "eV", "default": 2.0, "min": 0.5, "max": 20.0},
            "width_max_nm": {"unit": "纳米", "default": 2.0, "min": 0.1, "max": 10.0},
            "mass_kg": {"unit": "kg", "default": 9.11e-31, "min": 1e-34, "max": 1e-24},
        },
        "outputs": ["transmission"],
    },
    {
        "model_id": "harmonic_oscillator",
        "model_name": "量子谐振子",
        "category": "quantum",
        "inputs": {
            "angular_freq": {"unit": "rad/s", "default": 1e15, "min": 1e13, "max": 1e17},
            "level_max": {"unit": "个", "default": 10.0, "min": 2.0, "max": 50.0},
        },
        "outputs": ["energy_eV"],
    },
    {
        "model_id": "wave_packet",
        "model_name": "波包扩散",
        "category": "quantum",
        "inputs": {
            "initial_position": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 10.0},
            "initial_width": {"unit": "无量纲", "default": 1.0, "min": 0.2, "max": 5.0},
        },
        "outputs": ["t_0", "t_2", "t_5", "t_10"],
    },
    {
        "model_id": "harmonic_wavefunction",
        "model_name": "谐振子波函数",
        "category": "quantum",
        "inputs": {},
        "outputs": ["n0", "n1", "n2", "n3"],
    },
    {
        "model_id": "hydrogen_wavefunction",
        "model_name": "氢原子波函数",
        "category": "quantum",
        "inputs": {},
        "outputs": ["p_1s", "p_2s", "p_2p"],
    },
    {
        "model_id": "rabi_oscillation",
        "model_name": "拉比振荡",
        "category": "quantum",
        "inputs": {
            "rabi_frequency": {"unit": "rad/s", "default": 1.0, "min": 0.1, "max": 10.0},
            "seconds": {"unit": "秒", "default": 12.0, "min": 1.0, "max": 60.0},
        },
        "outputs": ["p_up", "p_down"],
    },
    {
        "model_id": "bell_correlation",
        "model_name": "贝尔关联",
        "category": "quantum",
        "inputs": {},
        "outputs": ["correlation"],
    },
    {
        "model_id": "fermi_dirac",
        "model_name": "费米-狄拉克分布",
        "category": "quantum",
        "inputs": {
            "chemical_potential_eV": {"unit": "eV", "default": 2.0, "min": 0.0, "max": 5.0},
            "energy_min_eV": {"unit": "eV", "default": 0.0, "min": 0.0, "max": 2.0},
            "energy_max_eV": {"unit": "eV", "default": 4.0, "min": 2.0, "max": 10.0},
        },
        "outputs": ["T_300", "T_1000"],
    },
    {
        "model_id": "bose_einstein",
        "model_name": "玻色-爱因斯坦分布",
        "category": "quantum",
        "inputs": {
            "temperature_K": {"unit": "K", "default": 300.0, "min": 10.0, "max": 5000.0},
            "energy_min_eV": {"unit": "eV", "default": 0.001, "min": 0.0001, "max": 0.01},
            "energy_max_eV": {"unit": "eV", "default": 0.5, "min": 0.1, "max": 2.0},
        },
        "outputs": ["occupancy"],
    },
    {
        "model_id": "compton_scattering",
        "model_name": "康普顿散射",
        "category": "quantum",
        "inputs": {},
        "outputs": ["wavelength_shift_pm"],
    },
    {
        "model_id": "zeeman_effect",
        "model_name": "塞曼效应",
        "category": "quantum",
        "inputs": {
            "magnetic_field_max_T": {"unit": "T", "default": 10.0, "min": 0.1, "max": 50.0},
        },
        "outputs": ["energy_split_meV"],
    },
    {
        "model_id": "photon_number_density",
        "model_name": "光子数密度",
        "category": "quantum",
        "inputs": {
            "temp_min_K": {"unit": "K", "default": 100.0, "min": 1.0, "max": 500.0},
            "temp_max_K": {"unit": "K", "default": 5000.0, "min": 500.0, "max": 20000.0},
        },
        "outputs": ["photon_density"],
    },
    {
        "model_id": "gravity_model",
        "model_name": "引力迁移模型",
        "category": "migration",
        "inputs": {
            "population_i": {"unit": "人", "default": 1000000.0, "min": 10000.0, "max": 100000000.0},
            "population_j": {"unit": "人", "default": 500000.0, "min": 10000.0, "max": 100000000.0},
            "gravity_constant": {"unit": "无量纲", "default": 1e-6, "min": 1e-9, "max": 1e-3},
            "distance_min_km": {"unit": "km", "default": 50.0, "min": 10.0, "max": 500.0},
            "distance_max_km": {"unit": "km", "default": 1000.0, "min": 100.0, "max": 5000.0},
        },
        "outputs": ["migration_flow"],
    },
    {
        "model_id": "push_pull_factors",
        "model_name": "推拉因素",
        "category": "migration",
        "inputs": {
            "wage_gap_max": {"unit": "倍", "default": 5.0, "min": 1.0, "max": 20.0},
            "elasticity": {"unit": "无量纲", "default": 0.8, "min": 0.1, "max": 3.0},
            "base_rate": {"unit": "%", "default": 0.5, "min": 0.05, "max": 5.0},
        },
        "outputs": ["migration_rate"],
    },
    {
        "model_id": "urbanization_curve",
        "model_name": "城市化 S 曲线",
        "category": "migration",
        "inputs": {
            "urbanization_max": {"unit": "%", "default": 80.0, "min": 30.0, "max": 100.0},
            "rate": {"unit": "1/年", "default": 0.05, "min": 0.01, "max": 0.3},
            "midpoint_year": {"unit": "年", "default": 2000.0, "min": 1900.0, "max": 2050.0},
            "years": {"unit": "年", "default": 100.0, "min": 20.0, "max": 300.0},
        },
        "outputs": ["urbanization_percent"],
    },
    {
        "model_id": "rural_urban_migration",
        "model_name": "城乡迁移",
        "category": "migration",
        "inputs": {
            "migration_rate": {"unit": "1/年", "default": 0.03, "min": 0.005, "max": 0.2},
            "rural_initial": {"unit": "万人", "default": 800.0, "min": 10.0, "max": 10000.0},
            "urban_initial": {"unit": "万人", "default": 200.0, "min": 10.0, "max": 10000.0},
            "years": {"unit": "年", "default": 50.0, "min": 5.0, "max": 200.0},
        },
        "outputs": ["rural", "urban"],
    },
    {
        "model_id": "migration_network",
        "model_name": "多城市迁移网络",
        "category": "migration",
        "inputs": {
            "flow_constant": {"unit": "无量纲", "default": 0.02, "min": 0.001, "max": 0.5},
            "years": {"unit": "年", "default": 30.0, "min": 5.0, "max": 100.0},
        },
        "outputs": ["city_1", "city_2", "city_3", "city_4", "city_5"],
    },
    {
        "model_id": "distance_decay",
        "model_name": "距离衰减",
        "category": "migration",
        "inputs": {
            "decay_coefficient": {"unit": "1/km", "default": 0.003, "min": 0.0001, "max": 0.05},
            "distance_max_km": {"unit": "km", "default": 2000.0, "min": 100.0, "max": 10000.0},
        },
        "outputs": ["migration_probability"],
    },
    {
        "model_id": "chain_migration",
        "model_name": "链式迁移",
        "category": "migration",
        "inputs": {
            "initial_rate": {"unit": "1/年", "default": 0.02, "min": 0.001, "max": 0.2},
            "network_effect": {"unit": "无量纲", "default": 0.5, "min": 0.0, "max": 3.0},
            "years": {"unit": "年", "default": 30.0, "min": 5.0, "max": 100.0},
        },
        "outputs": ["cumulative_migrants"],
    },
    {
        "model_id": "brain_drain",
        "model_name": "人才外流",
        "category": "migration",
        "inputs": {
            "wage_gap_max": {"unit": "倍", "default": 8.0, "min": 1.0, "max": 30.0},
            "emigration_max": {"unit": "%", "default": 30.0, "min": 1.0, "max": 80.0},
            "steepness": {"unit": "无量纲", "default": 1.5, "min": 0.1, "max": 5.0},
        },
        "outputs": ["emigration_rate"],
    },
    {
        "model_id": "refugee_movement",
        "model_name": "难民流动",
        "category": "migration",
        "inputs": {
            "crisis_min": {"unit": "级", "default": 1.0, "min": 0.0, "max": 5.0},
            "crisis_max": {"unit": "级", "default": 10.0, "min": 5.0, "max": 10.0},
            "origin_population": {"unit": "万人", "default": 10.0, "min": 1.0, "max": 1000.0},
        },
        "outputs": ["refugee_flow"],
    },
    {
        "model_id": "interprovincial_migration",
        "model_name": "省际迁移",
        "category": "migration",
        "inputs": {
            "gdp_min": {"unit": "千元", "default": 20.0, "min": 5.0, "max": 50.0},
            "gdp_max": {"unit": "千元", "default": 120.0, "min": 50.0, "max": 300.0},
            "coefficient": {"unit": "无量纲", "default": 0.15, "min": 0.01, "max": 1.0},
            "intercept": {"unit": "‰", "default": -3.0, "min": -20.0, "max": 10.0},
        },
        "outputs": ["net_migration_rate"],
    },
    {
        "model_id": "age_migration_profile",
        "model_name": "年龄迁移率剖面",
        "category": "migration",
        "inputs": {},
        "outputs": ["migration_rate"],
    },
    {
        "model_id": "step_migration",
        "model_name": "阶梯迁移",
        "category": "migration",
        "inputs": {},
        "outputs": ["migrants"],
    },
    {
        "model_id": "diaspora_growth",
        "model_name": "侨民增长",
        "category": "migration",
        "inputs": {
            "carrying_capacity": {"unit": "万人", "default": 50.0, "min": 1.0, "max": 1000.0},
            "growth_rate": {"unit": "1/年", "default": 0.15, "min": 0.01, "max": 0.5},
            "initial_diaspora": {"unit": "万人", "default": 1.0, "min": 0.1, "max": 100.0},
            "years": {"unit": "年", "default": 50.0, "min": 5.0, "max": 200.0},
        },
        "outputs": ["diaspora"],
    },
    {
        "model_id": "return_migration",
        "model_name": "回流迁移",
        "category": "migration",
        "inputs": {
            "years_abroad_max": {"unit": "年", "default": 30.0, "min": 5.0, "max": 60.0},
        },
        "outputs": ["return_share"],
    },
    {
        "model_id": "climate_migration",
        "model_name": "气候移民",
        "category": "migration",
        "inputs": {
            "rise_min_cm": {"unit": "cm", "default": 0.0, "min": 0.0, "max": 20.0},
            "rise_max_cm": {"unit": "cm", "default": 100.0, "min": 20.0, "max": 300.0},
            "coastal_population": {"unit": "万人", "default": 100.0, "min": 1.0, "max": 10000.0},
            "sensitivity": {"unit": "无量纲", "default": 0.8, "min": 0.1, "max": 2.0},
        },
        "outputs": ["climate_migrants"],
    },
    {
        "model_id": "assimilation_model",
        "model_name": "移民融入",
        "category": "migration",
        "inputs": {
            "assimilation_rate": {"unit": "1/年", "default": 0.1, "min": 0.01, "max": 0.5},
            "years": {"unit": "年", "default": 40.0, "min": 5.0, "max": 100.0},
        },
        "outputs": ["integration_index"],
    },
    {
        "model_id": "prisoners_dilemma",
        "model_name": "囚徒困境",
        "category": "game_theory",
        "inputs": {
            "temptation_min": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 3.0},
            "temptation_max": {"unit": "无量纲", "default": 5.0, "min": 3.0, "max": 10.0},
            "reward": {"unit": "无量纲", "default": 3.0, "min": 1.0, "max": 10.0},
            "punishment": {"unit": "无量纲", "default": 1.0, "min": 0.0, "max": 10.0},
        },
        "outputs": ["mutual_cooperation", "mutual_defection", "nash_incentive_gap"],
    },
    {
        "model_id": "mixed_strategy",
        "model_name": "混合策略均衡",
        "category": "game_theory",
        "inputs": {
            "payoff_a": {"unit": "无量纲", "default": 4.0, "min": 1.0, "max": 10.0},
            "param_min": {"unit": "无量纲", "default": 0.0, "min": -5.0, "max": 2.0},
            "param_max": {"unit": "无量纲", "default": 8.0, "min": 3.0, "max": 20.0},
        },
        "outputs": ["p1_probability", "p2_probability"],
    },
    {
        "model_id": "chicken_game",
        "model_name": "斗鸡博弈",
        "category": "game_theory",
        "inputs": {
            "swerve_payoff_min": {"unit": "无量纲", "default": 0.0, "min": -5.0, "max": 2.0},
            "swerve_payoff_max": {"unit": "无量纲", "default": 6.0, "min": 2.0, "max": 10.0},
            "crash_payoff": {"unit": "无量纲", "default": -10.0, "min": -20.0, "max": 0.0},
            "win_payoff": {"unit": "无量纲", "default": 8.0, "min": 1.0, "max": 20.0},
        },
        "outputs": ["both_swerve", "crash", "win"],
    },
    {
        "model_id": "stag_hunt",
        "model_name": "猎鹿博弈",
        "category": "game_theory",
        "inputs": {
            "risk_min": {"unit": "无量纲", "default": 1.0, "min": 0.0, "max": 5.0},
            "risk_max": {"unit": "无量纲", "default": 7.0, "min": 5.0, "max": 15.0},
            "stag_payoff": {"unit": "无量纲", "default": 8.0, "min": 2.0, "max": 20.0},
            "hare_payoff": {"unit": "无量纲", "default": 3.0, "min": 0.0, "max": 10.0},
        },
        "outputs": ["stag_hunt", "safe_hare", "defect_gain"],
    },
    {
        "model_id": "battle_of_sexes",
        "model_name": "性别战",
        "category": "game_theory",
        "inputs": {
            "payoff_a": {"unit": "无量纲", "default": 6.0, "min": 1.0, "max": 10.0},
            "payoff_b": {"unit": "无量纲", "default": 4.0, "min": 1.0, "max": 10.0},
            "param_min": {"unit": "无量纲", "default": 0.0, "min": -5.0, "max": 5.0},
            "param_max": {"unit": "无量纲", "default": 10.0, "min": 5.0, "max": 20.0},
        },
        "outputs": ["coord_a", "coord_b", "mismatch"],
    },
    {
        "model_id": "ultimatum_game",
        "model_name": "最后通牒博弈",
        "category": "game_theory",
        "inputs": {
            "threshold_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.3},
            "threshold_max": {"unit": "无量纲", "default": 0.5, "min": 0.3, "max": 1.0},
            "total_amount": {"unit": "元", "default": 100.0, "min": 10.0, "max": 10000.0},
        },
        "outputs": ["optimal_offer", "proposer_keep"],
    },
    {
        "model_id": "dictator_game",
        "model_name": "独裁者博弈",
        "category": "game_theory",
        "inputs": {
            "altruism_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.5},
            "altruism_max": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 5.0},
        },
        "outputs": ["donation_share"],
    },
    {
        "model_id": "public_goods_game",
        "model_name": "公共品博弈",
        "category": "game_theory",
        "inputs": {
            "multiplier_min": {"unit": "倍", "default": 0.1, "min": 0.0, "max": 1.0},
            "multiplier_max": {"unit": "倍", "default": 2.0, "min": 1.0, "max": 5.0},
            "group_size": {"unit": "人", "default": 4.0, "min": 2.0, "max": 20.0},
        },
        "outputs": ["per_capita_return", "cooperation_incentive"],
    },
    {
        "model_id": "iterated_pd",
        "model_name": "重复囚徒困境",
        "category": "game_theory",
        "inputs": {
            "rounds": {"unit": "轮", "default": 50.0, "min": 10.0, "max": 500.0},
            "temptation": {"unit": "无量纲", "default": 5.0, "min": 1.0, "max": 10.0},
            "reward": {"unit": "无量纲", "default": 3.0, "min": 1.0, "max": 10.0},
            "punishment": {"unit": "无量纲", "default": 1.0, "min": 0.0, "max": 10.0},
            "sucker": {"unit": "无量纲", "default": 0.0, "min": -5.0, "max": 5.0},
        },
        "outputs": ["TFT", "ALLD", "ALLC"],
    },
    {
        "model_id": "replicator_dynamics",
        "model_name": "复制者动力学",
        "category": "game_theory",
        "inputs": {
            "benefit": {"unit": "无量纲", "default": 4.0, "min": 0.5, "max": 20.0},
            "cooperation_cost": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
            "initial_cooperators": {"unit": "无量纲", "default": 0.3, "min": 0.01, "max": 0.99},
            "time": {"unit": "单位", "default": 50.0, "min": 5.0, "max": 200.0},
        },
        "outputs": ["cooperator_fraction"],
    },
    {
        "model_id": "hawk_dove",
        "model_name": "鹰鸽博弈",
        "category": "game_theory",
        "inputs": {
            "resource_value": {"unit": "无量纲", "default": 50.0, "min": 5.0, "max": 200.0},
            "cost_min": {"unit": "无量纲", "default": 10.0, "min": 1.0, "max": 50.0},
            "cost_max": {"unit": "无量纲", "default": 200.0, "min": 50.0, "max": 500.0},
        },
        "outputs": ["hawk_fraction", "dove_fraction"],
    },
    {
        "model_id": "coordination_network",
        "model_name": "网络协调博弈",
        "category": "game_theory",
        "inputs": {
            "coordination_threshold": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 0.9},
            "benefit": {"unit": "无量纲", "default": 2.0, "min": 0.5, "max": 10.0},
            "initial_a": {"unit": "无量纲", "default": 0.4, "min": 0.01, "max": 0.99},
            "time": {"unit": "单位", "default": 30.0, "min": 5.0, "max": 200.0},
        },
        "outputs": ["a_fraction", "b_fraction"],
    },
    {
        "model_id": "auction_first_price",
        "model_name": "首价密封拍卖",
        "category": "game_theory",
        "inputs": {
            "private_value": {"unit": "元", "default": 100.0, "min": 10.0, "max": 100000.0},
            "bidders_min": {"unit": "人", "default": 2.0, "min": 2.0, "max": 10.0},
            "bidders_max": {"unit": "人", "default": 20.0, "min": 10.0, "max": 100.0},
        },
        "outputs": ["optimal_bid"],
    },
    {
        "model_id": "auction_second_price",
        "model_name": "次价拍卖",
        "category": "game_theory",
        "inputs": {
            "private_value": {"unit": "元", "default": 100.0, "min": 10.0, "max": 100000.0},
            "bidders_min": {"unit": "人", "default": 2.0, "min": 2.0, "max": 10.0},
            "bidders_max": {"unit": "人", "default": 20.0, "min": 10.0, "max": 100.0},
        },
        "outputs": ["expected_price"],
    },
    {
        "model_id": "signaling_game",
        "model_name": "信号博弈",
        "category": "game_theory",
        "inputs": {
            "high_productivity": {"unit": "无量纲", "default": 100.0, "min": 10.0, "max": 500.0},
            "low_productivity": {"unit": "无量纲", "default": 40.0, "min": 5.0, "max": 200.0},
            "cost_low_min": {"unit": "元/年", "default": 10.0, "min": 1.0, "max": 30.0},
            "cost_low_max": {"unit": "元/年", "default": 80.0, "min": 30.0, "max": 300.0},
        },
        "outputs": ["separating_threshold"],
    },
    {
        "model_id": "supply_demand",
        "model_name": "供需均衡",
        "category": "economics",
        "inputs": {
            "demand_intercept": {"unit": "件", "default": 100.0, "min": 10.0, "max": 1000.0},
            "demand_slope": {"unit": "件/元", "default": 2.0, "min": 0.1, "max": 20.0},
            "supply_intercept": {"unit": "件", "default": 0.0, "min": -100.0, "max": 100.0},
            "supply_slope": {"unit": "件/元", "default": 3.0, "min": 0.1, "max": 20.0},
            "price_max": {"unit": "元", "default": 40.0, "min": 5.0, "max": 200.0},
        },
        "outputs": ["demand", "supply"],
    },
    {
        "model_id": "price_elasticity",
        "model_name": "价格弹性",
        "category": "economics",
        "inputs": {
            "price_max": {"unit": "元", "default": 50.0, "min": 5.0, "max": 500.0},
            "base_quantity": {"unit": "件", "default": 100.0, "min": 10.0, "max": 10000.0},
        },
        "outputs": ["elastic_demand", "inelastic_demand"],
    },
    {
        "model_id": "cobweb_model",
        "model_name": "蛛网模型",
        "category": "economics",
        "inputs": {
            "demand_intercept": {"unit": "件", "default": 80.0, "min": 10.0, "max": 500.0},
            "supply_slope": {"unit": "件/元", "default": 2.5, "min": 0.1, "max": 10.0},
            "demand_slope": {"unit": "件/元", "default": 1.0, "min": 0.1, "max": 10.0},
            "initial_price": {"unit": "元", "default": 60.0, "min": 1.0, "max": 200.0},
            "periods": {"unit": "期", "default": 30.0, "min": 5.0, "max": 100.0},
        },
        "outputs": ["price"],
    },
    {
        "model_id": "solow_growth",
        "model_name": "索洛增长模型",
        "category": "economics",
        "inputs": {
            "savings_rate": {"unit": "无量纲", "default": 0.3, "min": 0.05, "max": 0.8},
            "capital_share": {"unit": "无量纲", "default": 0.33, "min": 0.1, "max": 0.8},
            "depreciation": {"unit": "1/年", "default": 0.1, "min": 0.01, "max": 0.5},
            "initial_capital": {"unit": "无量纲", "default": 1.0, "min": 0.01, "max": 100.0},
            "years": {"unit": "年", "default": 100.0, "min": 10.0, "max": 300.0},
        },
        "outputs": ["capital_per_worker", "output_per_worker"],
    },
    {
        "model_id": "keynesian_multiplier",
        "model_name": "凯恩斯乘数",
        "category": "economics",
        "inputs": {
            "mpc_min": {"unit": "无量纲", "default": 0.1, "min": 0.0, "max": 0.5},
            "mpc_max": {"unit": "无量纲", "default": 0.95, "min": 0.5, "max": 0.99},
            "gov_spending": {"unit": "亿元", "default": 100.0, "min": 10.0, "max": 10000.0},
        },
        "outputs": ["multiplier", "income_change"],
    },
    {
        "model_id": "is_curve",
        "model_name": "IS 曲线",
        "category": "economics",
        "inputs": {
            "autonomous_spending": {"unit": "亿元", "default": 200.0, "min": 10.0, "max": 1000.0},
            "multiplier": {"unit": "无量纲", "default": 2.5, "min": 1.0, "max": 10.0},
            "interest_sensitivity": {"unit": "亿元/%", "default": 20.0, "min": 1.0, "max": 100.0},
            "rate_max": {"unit": "%", "default": 10.0, "min": 1.0, "max": 30.0},
        },
        "outputs": ["output"],
    },
    {
        "model_id": "phillips_curve",
        "model_name": "菲利普斯曲线",
        "category": "economics",
        "inputs": {
            "expected_inflation": {"unit": "%", "default": 2.0, "min": 0.0, "max": 10.0},
            "natural_unemployment": {"unit": "%", "default": 5.0, "min": 2.0, "max": 10.0},
            "coefficient": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 2.0},
            "unemployment_min": {"unit": "%", "default": 1.0, "min": 0.5, "max": 5.0},
            "unemployment_max": {"unit": "%", "default": 12.0, "min": 5.0, "max": 20.0},
        },
        "outputs": ["inflation"],
    },
    {
        "model_id": "okun_law",
        "model_name": "奥肯定律",
        "category": "economics",
        "inputs": {
            "okun_coefficient": {"unit": "无量纲", "default": 2.0, "min": 1.0, "max": 3.0},
            "natural_unemployment": {"unit": "%", "default": 5.0, "min": 2.0, "max": 10.0},
            "gdp_gap_min": {"unit": "%", "default": -8.0, "min": -15.0, "max": 0.0},
            "gdp_gap_max": {"unit": "%", "default": 8.0, "min": 0.0, "max": 15.0},
        },
        "outputs": ["unemployment"],
    },
    {
        "model_id": "utility_maximization",
        "model_name": "效用最大化",
        "category": "economics",
        "inputs": {
            "income": {"unit": "元", "default": 100.0, "min": 10.0, "max": 10000.0},
            "alpha": {"unit": "无量纲", "default": 0.4, "min": 0.1, "max": 0.9},
            "price_x_min": {"unit": "元", "default": 1.0, "min": 0.5, "max": 10.0},
            "price_x_max": {"unit": "元", "default": 10.0, "min": 5.0, "max": 100.0},
            "price_y": {"unit": "元", "default": 2.0, "min": 0.5, "max": 20.0},
        },
        "outputs": ["optimal_x", "optimal_y"],
    },
    {
        "model_id": "indifference_curve",
        "model_name": "无差异曲线",
        "category": "economics",
        "inputs": {
            "utility_level": {"unit": "无量纲", "default": 50.0, "min": 5.0, "max": 500.0},
            "alpha": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 0.9},
            "x_min": {"unit": "件", "default": 1.0, "min": 0.1, "max": 10.0},
            "x_max": {"unit": "件", "default": 100.0, "min": 10.0, "max": 1000.0},
        },
        "outputs": ["y"],
    },
    {
        "model_id": "lorenz_curve",
        "model_name": "洛伦兹曲线",
        "category": "economics",
        "inputs": {
            "gini_param": {"unit": "无量纲", "default": 0.4, "min": 0.0, "max": 3.0},
        },
        "outputs": ["perfect_equality", "unequal"],
    },
    {
        "model_id": "compound_interest",
        "model_name": "复利计算",
        "category": "economics",
        "inputs": {
            "principal": {"unit": "元", "default": 10000.0, "min": 100.0, "max": 10000000.0},
            "annual_rate": {"unit": "1/年", "default": 0.05, "min": 0.001, "max": 0.5},
            "years": {"unit": "年", "default": 30.0, "min": 1.0, "max": 100.0},
        },
        "outputs": ["amount"],
    },
    {
        "model_id": "net_present_value",
        "model_name": "净现值",
        "category": "economics",
        "inputs": {
            "annual_cash_flow": {"unit": "元/年", "default": 1000.0, "min": 100.0, "max": 1000000.0},
            "years": {"unit": "年", "default": 10.0, "min": 1.0, "max": 50.0},
            "initial_investment": {"unit": "元", "default": 5000.0, "min": 100.0, "max": 10000000.0},
            "rate_min": {"unit": "1/年", "default": 0.01, "min": 0.0, "max": 0.1},
            "rate_max": {"unit": "1/年", "default": 0.3, "min": 0.1, "max": 0.5},
        },
        "outputs": ["npv"],
    },
    {
        "model_id": "cost_curves",
        "model_name": "成本曲线",
        "category": "economics",
        "inputs": {
            "fixed_cost": {"unit": "元", "default": 100.0, "min": 1.0, "max": 10000.0},
            "variable_coefficient": {"unit": "元/件", "default": 2.0, "min": 0.1, "max": 50.0},
            "quantity_max": {"unit": "件", "default": 50.0, "min": 10.0, "max": 500.0},
        },
        "outputs": ["total_cost", "average_cost", "marginal_cost"],
    },
    {
        "model_id": "monopoly_markup",
        "model_name": "垄断加成",
        "category": "economics",
        "inputs": {
            "elasticity_min": {"unit": "无量纲", "default": 1.1, "min": 1.01, "max": 3.0},
            "elasticity_max": {"unit": "无量纲", "default": 10.0, "min": 3.0, "max": 50.0},
        },
        "outputs": ["markup_lerner"],
    },
    {
        "model_id": "pigou_tax",
        "model_name": "庇古税",
        "category": "economics",
        "inputs": {
            "damage_min": {"unit": "元/单位", "default": 1.0, "min": 0.1, "max": 10.0},
            "damage_max": {"unit": "元/单位", "default": 50.0, "min": 10.0, "max": 200.0},
        },
        "outputs": ["optimal_tax"],
    },
    {
        "model_id": "ppp_exchange",
        "model_name": "购买力平价",
        "category": "economics",
        "inputs": {
            "foreign_price": {"unit": "外币", "default": 1.0, "min": 0.1, "max": 10.0},
            "domestic_min": {"unit": "本币", "default": 1.0, "min": 0.5, "max": 5.0},
            "domestic_max": {"unit": "本币", "default": 10.0, "min": 5.0, "max": 50.0},
        },
        "outputs": ["ppp_exchange_rate"],
    },
    {
        "model_id": "opinion_dynamics",
        "model_name": "观点动力学",
        "category": "sociology",
        "inputs": {
            "confidence_bound": {"unit": "无量纲", "default": 0.3, "min": 0.05, "max": 0.9},
            "rounds": {"unit": "轮", "default": 50.0, "min": 10.0, "max": 300.0},
        },
        "outputs": ["variance"],
    },
    {
        "model_id": "threshold_contagion",
        "model_name": "阈值传染",
        "category": "sociology",
        "inputs": {
            "steps": {"unit": "步", "default": 100.0, "min": 20.0, "max": 500.0},
        },
        "outputs": ["participants"],
    },
    {
        "model_id": "diffusion_of_innovation",
        "model_name": "创新扩散",
        "category": "sociology",
        "inputs": {
            "innovator_rate": {"unit": "1/年", "default": 0.03, "min": 0.001, "max": 0.2},
            "imitator_rate": {"unit": "1/年", "default": 0.38, "min": 0.01, "max": 1.0},
            "population": {"unit": "人", "default": 1000.0, "min": 100.0, "max": 100000.0},
            "years": {"unit": "年", "default": 30.0, "min": 5.0, "max": 100.0},
        },
        "outputs": ["cumulative_adopters"],
    },
    {
        "model_id": "social_influence",
        "model_name": "社会从众",
        "category": "sociology",
        "inputs": {
            "group_max": {"unit": "人", "default": 15.0, "min": 2.0, "max": 50.0},
            "conformity_max": {"unit": "无量纲", "default": 0.37, "min": 0.1, "max": 0.9},
        },
        "outputs": ["conformity_rate"],
    },
    {
        "model_id": "segregation_model",
        "model_name": "谢林隔离模型",
        "category": "sociology",
        "inputs": {
            "tolerance": {"unit": "无量纲", "default": 0.4, "min": 0.1, "max": 0.9},
            "steps": {"unit": "步", "default": 60.0, "min": 10.0, "max": 300.0},
        },
        "outputs": ["segregation_index"],
    },
    {
        "model_id": "network_closure",
        "model_name": "网络闭合",
        "category": "sociology",
        "inputs": {
            "steps": {"unit": "步", "default": 80.0, "min": 10.0, "max": 300.0},
        },
        "outputs": ["triangles"],
    },
    {
        "model_id": "status_hierarchy",
        "model_name": "地位层级",
        "category": "sociology",
        "inputs": {
            "exponent": {"unit": "无量纲", "default": 2.0, "min": 1.0, "max": 4.0},
        },
        "outputs": ["status_share"],
    },
    {
        "model_id": "collective_action",
        "model_name": "集体行动",
        "category": "sociology",
        "inputs": {
            "group_min": {"unit": "人", "default": 2.0, "min": 2.0, "max": 20.0},
            "group_max": {"unit": "人", "default": 100.0, "min": 20.0, "max": 1000.0},
            "participation_cost": {"unit": "无量纲", "default": 0.3, "min": 0.0, "max": 1.0},
        },
        "outputs": ["participation_rate"],
    },
    {
        "model_id": "rumor_spreading",
        "model_name": "谣言传播",
        "category": "sociology",
        "inputs": {
            "spread_rate": {"unit": "1/步", "default": 0.3, "min": 0.05, "max": 1.0},
            "initial_aware": {"unit": "无量纲", "default": 0.01, "min": 0.001, "max": 0.2},
            "steps": {"unit": "步", "default": 60.0, "min": 10.0, "max": 200.0},
        },
        "outputs": ["aware_fraction"],
    },
    {
        "model_id": "cultural_drift",
        "model_name": "文化漂移",
        "category": "sociology",
        "inputs": {
            "steps": {"unit": "步", "default": 200.0, "min": 20.0, "max": 1000.0},
        },
        "outputs": ["cultural_diversity"],
    },
    {
        "model_id": "trust_game",
        "model_name": "信任博弈",
        "category": "sociology",
        "inputs": {
            "trust_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.5},
            "trust_max": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 1.0},
            "multiplier": {"unit": "倍", "default": 3.0, "min": 1.5, "max": 5.0},
        },
        "outputs": ["investor_return", "trustee_gain"],
    },
    {
        "model_id": "social_mobility",
        "model_name": "代际流动",
        "category": "sociology",
        "inputs": {
            "mobility_rate": {"unit": "1/代", "default": 0.2, "min": 0.01, "max": 0.5},
            "generations": {"unit": "代", "default": 40.0, "min": 5.0, "max": 100.0},
        },
        "outputs": ["upper", "middle", "lower"],
    },
    {
        "model_id": "crime_deterrence",
        "model_name": "犯罪威慑",
        "category": "sociology",
        "inputs": {
            "severity_min": {"unit": "级", "default": 0.0, "min": 0.0, "max": 3.0},
            "severity_max": {"unit": "级", "default": 10.0, "min": 3.0, "max": 20.0},
            "base_crime_rate": {"unit": "‰", "default": 10.0, "min": 1.0, "max": 100.0},
            "elasticity": {"unit": "无量纲", "default": 0.5, "min": 0.05, "max": 2.0},
        },
        "outputs": ["crime_rate"],
    },
    {
        "model_id": "digital_divide",
        "model_name": "数字鸿沟",
        "category": "sociology",
        "inputs": {
            "income_min": {"unit": "千元", "default": 1.0, "min": 0.5, "max": 5.0},
            "income_max": {"unit": "千元", "default": 50.0, "min": 10.0, "max": 200.0},
            "saturation": {"unit": "%", "default": 95.0, "min": 50.0, "max": 100.0},
            "steepness": {"unit": "无量纲", "default": 0.15, "min": 0.01, "max": 1.0},
        },
        "outputs": ["internet_adoption"],
    },
    {
        "model_id": "household_size",
        "model_name": "家庭规模",
        "category": "sociology",
        "inputs": {
            "urbanization_min": {"unit": "%", "default": 20.0, "min": 0.0, "max": 50.0},
            "urbanization_max": {"unit": "%", "default": 90.0, "min": 50.0, "max": 100.0},
            "rural_household": {"unit": "人", "default": 4.5, "min": 2.0, "max": 8.0},
            "urban_household": {"unit": "人", "default": 2.6, "min": 1.0, "max": 5.0},
        },
        "outputs": ["avg_household_size"],
    },
    {
        "model_id": "social_capital",
        "model_name": "社会资本",
        "category": "sociology",
        "inputs": {
            "density_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.3},
            "density_max": {"unit": "无量纲", "default": 1.0, "min": 0.3, "max": 1.0},
        },
        "outputs": ["cooperation_level"],
    },
    {
        "model_id": "greenshields_model",
        "model_name": "格林希尔兹模型",
        "category": "transportation",
        "inputs": {
            "free_speed_kmh": {"unit": "km/h", "default": 100.0, "min": 20.0, "max": 140.0},
            "jam_density": {"unit": "辆/km", "default": 120.0, "min": 50.0, "max": 300.0},
        },
        "outputs": ["speed", "flow"],
    },
    {
        "model_id": "car_following",
        "model_name": "跟驰模型",
        "category": "transportation",
        "inputs": {
            "free_speed_m_s": {"unit": "m/s", "default": 20.0, "min": 5.0, "max": 40.0},
            "acceleration": {"unit": "m/s²", "default": 2.0, "min": 0.5, "max": 5.0},
            "deceleration": {"unit": "m/s²", "default": 3.0, "min": 0.5, "max": 8.0},
            "seconds": {"unit": "秒", "default": 30.0, "min": 5.0, "max": 120.0},
        },
        "outputs": ["lead_position", "follower_position"],
    },
    {
        "model_id": "traffic_fundamental",
        "model_name": "交通流基本图",
        "category": "transportation",
        "inputs": {
            "max_flow": {"unit": "辆/h", "default": 2000.0, "min": 500.0, "max": 5000.0},
            "critical_density": {"unit": "辆/km", "default": 30.0, "min": 10.0, "max": 60.0},
            "jam_density": {"unit": "辆/km", "default": 120.0, "min": 50.0, "max": 300.0},
        },
        "outputs": ["flow"],
    },
    {
        "model_id": "bottleneck_queue",
        "model_name": "瓶颈排队",
        "category": "transportation",
        "inputs": {
            "arrival_rate": {"unit": "辆/h", "default": 1800.0, "min": 500.0, "max": 5000.0},
            "capacity": {"unit": "辆/h", "default": 1500.0, "min": 500.0, "max": 4000.0},
            "minutes": {"unit": "分钟", "default": 60.0, "min": 5.0, "max": 300.0},
        },
        "outputs": ["queue_length"],
    },
    {
        "model_id": "trip_generation",
        "model_name": "出行生成",
        "category": "transportation",
        "inputs": {
            "population_min": {"unit": "人", "default": 1000.0, "min": 100.0, "max": 10000.0},
            "population_max": {"unit": "人", "default": 100000.0, "min": 10000.0, "max": 1000000.0},
            "trip_rate": {"unit": "次/人·日", "default": 2.5, "min": 0.5, "max": 5.0},
        },
        "outputs": ["daily_trips"],
    },
    {
        "model_id": "modal_split",
        "model_name": "方式划分",
        "category": "transportation",
        "inputs": {
            "time_diff_min": {"unit": "分钟", "default": -20.0, "min": -60.0, "max": 0.0},
            "time_diff_max": {"unit": "分钟", "default": 20.0, "min": 0.0, "max": 60.0},
            "sensitivity": {"unit": "无量纲", "default": 0.15, "min": 0.01, "max": 1.0},
        },
        "outputs": ["car_share", "transit_share"],
    },
    {
        "model_id": "braess_paradox",
        "model_name": "布雷斯悖论",
        "category": "transportation",
        "inputs": {
            "demand_min": {"unit": "百辆", "default": 1.0, "min": 1.0, "max": 5.0},
            "demand_max": {"unit": "百辆", "default": 10.0, "min": 5.0, "max": 20.0},
        },
        "outputs": ["without_new_road", "with_new_road"],
    },
    {
        "model_id": "user_equilibrium",
        "model_name": "用户均衡与系统最优",
        "category": "transportation",
        "inputs": {
            "demand_min": {"unit": "辆/h", "default": 100.0, "min": 10.0, "max": 500.0},
            "demand_max": {"unit": "辆/h", "default": 2000.0, "min": 500.0, "max": 5000.0},
        },
        "outputs": ["user_equilibrium", "system_optimum"],
    },
    {
        "model_id": "transit_frequency",
        "model_name": "公交发车间隔",
        "category": "transportation",
        "inputs": {
            "headway_max_min": {"unit": "分钟", "default": 30.0, "min": 5.0, "max": 60.0},
        },
        "outputs": ["avg_wait_min"],
    },
    {
        "model_id": "congestion_pricing",
        "model_name": "拥堵收费",
        "category": "transportation",
        "inputs": {
            "demand_min": {"unit": "辆/h", "default": 500.0, "min": 100.0, "max": 2000.0},
            "demand_max": {"unit": "辆/h", "default": 5000.0, "min": 2000.0, "max": 10000.0},
            "capacity": {"unit": "辆/h", "default": 3000.0, "min": 1000.0, "max": 6000.0},
        },
        "outputs": ["optimal_toll"],
    },
    {
        "model_id": "parking_demand",
        "model_name": "停车需求",
        "category": "transportation",
        "inputs": {
            "trip_rate_min": {"unit": "次/人·日", "default": 0.5, "min": 0.1, "max": 2.0},
            "trip_rate_max": {"unit": "次/人·日", "default": 5.0, "min": 2.0, "max": 10.0},
            "area_km2": {"unit": "km²", "default": 10.0, "min": 1.0, "max": 100.0},
        },
        "outputs": ["parking_spaces"],
    },
    {
        "model_id": "pedestrian_flow",
        "model_name": "行人流基本图",
        "category": "transportation",
        "inputs": {
            "free_speed_m_s": {"unit": "m/s", "default": 1.4, "min": 0.8, "max": 2.0},
            "jam_density": {"unit": "人/m²", "default": 5.4, "min": 3.0, "max": 10.0},
        },
        "outputs": ["speed"],
    },
    {
        "model_id": "signal_timing",
        "model_name": "信号配时",
        "category": "transportation",
        "inputs": {
            "flow_min": {"unit": "辆/h", "default": 200.0, "min": 50.0, "max": 1000.0},
            "flow_max": {"unit": "辆/h", "default": 2000.0, "min": 1000.0, "max": 5000.0},
        },
        "outputs": ["optimal_cycle_s"],
    },
    {
        "model_id": "accident_risk",
        "model_name": "事故风险",
        "category": "transportation",
        "inputs": {
            "speed_min_kmh": {"unit": "km/h", "default": 30.0, "min": 10.0, "max": 80.0},
            "speed_max_kmh": {"unit": "km/h", "default": 160.0, "min": 80.0, "max": 300.0},
            "power_exponent": {"unit": "无量纲", "default": 4.0, "min": 1.0, "max": 6.0},
        },
        "outputs": ["relative_risk"],
    },
    {
        "model_id": "last_mile_logistics",
        "model_name": "末端配送",
        "category": "transportation",
        "inputs": {
            "density_min_km2": {"unit": "人/km²", "default": 100.0, "min": 10.0, "max": 1000.0},
            "density_max_km2": {"unit": "人/km²", "default": 10000.0, "min": 1000.0, "max": 50000.0},
            "fixed_route_cost": {"unit": "元", "default": 200.0, "min": 10.0, "max": 1000.0},
        },
        "outputs": ["cost_per_package"],
    },
    {
        "model_id": "black_scholes",
        "model_name": "布莱克-舒尔斯",
        "category": "finance",
        "inputs": {
            "strike_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
            "risk_free_rate": {"unit": "1/年", "default": 0.03, "min": 0.0, "max": 0.2},
            "volatility": {"unit": "1/√年", "default": 0.25, "min": 0.05, "max": 1.0},
            "maturity_years": {"unit": "年", "default": 1.0, "min": 0.1, "max": 10.0},
            "spot_min": {"unit": "元", "default": 50.0, "min": 10.0, "max": 100.0},
            "spot_max": {"unit": "元", "default": 200.0, "min": 100.0, "max": 1000.0},
        },
        "outputs": ["call_price"],
    },
    {
        "model_id": "option_payoff",
        "model_name": "期权损益",
        "category": "finance",
        "inputs": {
            "strike_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
            "premium": {"unit": "元", "default": 5.0, "min": 0.1, "max": 100.0},
            "spot_min": {"unit": "元", "default": 60.0, "min": 10.0, "max": 100.0},
            "spot_max": {"unit": "元", "default": 140.0, "min": 100.0, "max": 500.0},
        },
        "outputs": ["call_payoff", "put_payoff"],
    },
    {
        "model_id": "binomial_tree",
        "model_name": "二叉树定价",
        "category": "finance",
        "inputs": {
            "strike_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
            "spot_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
            "risk_free_rate": {"unit": "1/年", "default": 0.03, "min": 0.0, "max": 0.2},
            "volatility": {"unit": "1/√年", "default": 0.25, "min": 0.05, "max": 1.0},
            "maturity_years": {"unit": "年", "default": 1.0, "min": 0.1, "max": 10.0},
            "steps_max": {"unit": "步", "default": 100.0, "min": 10.0, "max": 500.0},
        },
        "outputs": ["option_price"],
    },
    {
        "model_id": "portfolio_frontier",
        "model_name": "投资组合前沿",
        "category": "finance",
        "inputs": {
            "return1": {"unit": "1/年", "default": 0.10, "min": 0.01, "max": 0.5},
            "return2": {"unit": "1/年", "default": 0.18, "min": 0.01, "max": 0.5},
            "std1": {"unit": "1/√年", "default": 0.15, "min": 0.02, "max": 0.8},
            "std2": {"unit": "1/√年", "default": 0.30, "min": 0.02, "max": 0.8},
            "correlation": {"unit": "无量纲", "default": 0.2, "min": -0.9, "max": 0.9},
        },
        "outputs": ["expected_return", "risk"],
    },
    {
        "model_id": "capm",
        "model_name": "资本资产定价模型",
        "category": "finance",
        "inputs": {
            "risk_free_rate": {"unit": "1/年", "default": 0.03, "min": 0.0, "max": 0.1},
            "market_return": {"unit": "1/年", "default": 0.10, "min": 0.03, "max": 0.3},
            "beta_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 1.0},
            "beta_max": {"unit": "无量纲", "default": 2.5, "min": 1.0, "max": 5.0},
        },
        "outputs": ["expected_return"],
    },
    {
        "model_id": "bond_pricing",
        "model_name": "债券定价",
        "category": "finance",
        "inputs": {
            "face_value": {"unit": "元", "default": 1000.0, "min": 100.0, "max": 100000.0},
            "coupon_rate": {"unit": "1/年", "default": 0.05, "min": 0.0, "max": 0.2},
            "years": {"unit": "年", "default": 10.0, "min": 1.0, "max": 50.0},
            "yield_min": {"unit": "1/年", "default": 0.01, "min": 0.0, "max": 0.1},
            "yield_max": {"unit": "1/年", "default": 0.15, "min": 0.05, "max": 0.3},
        },
        "outputs": ["bond_price"],
    },
    {
        "model_id": "duration_convexity",
        "model_name": "久期与凸性",
        "category": "finance",
        "inputs": {
            "face_value": {"unit": "元", "default": 1000.0, "min": 100.0, "max": 100000.0},
            "coupon_rate": {"unit": "1/年", "default": 0.05, "min": 0.0, "max": 0.2},
            "years": {"unit": "年", "default": 10.0, "min": 1.0, "max": 50.0},
            "current_yield": {"unit": "1/年", "default": 0.05, "min": 0.01, "max": 0.2},
            "yield_change_max": {"unit": "1/年", "default": 0.03, "min": 0.005, "max": 0.1},
        },
        "outputs": ["exact_price", "duration_approx"],
    },
    {
        "model_id": "annuity_pv",
        "model_name": "年金现值",
        "category": "finance",
        "inputs": {
            "payment": {"unit": "元/年", "default": 10000.0, "min": 1000.0, "max": 1000000.0},
            "years": {"unit": "年", "default": 20.0, "min": 1.0, "max": 100.0},
            "rate_min": {"unit": "1/年", "default": 0.01, "min": 0.001, "max": 0.1},
            "rate_max": {"unit": "1/年", "default": 0.2, "min": 0.05, "max": 0.5},
        },
        "outputs": ["present_value"],
    },
    {
        "model_id": "value_at_risk",
        "model_name": "风险价值",
        "category": "finance",
        "inputs": {
            "portfolio_value": {"unit": "元", "default": 1000000.0, "min": 10000.0, "max": 100000000.0},
            "volatility": {"unit": "1/天", "default": 0.02, "min": 0.001, "max": 0.2},
            "confidence_min": {"unit": "无量纲", "default": 0.90, "min": 0.8, "max": 0.95},
            "confidence_max": {"unit": "无量纲", "default": 0.999, "min": 0.95, "max": 0.9999},
        },
        "outputs": ["var"],
    },
    {
        "model_id": "sharpe_ratio",
        "model_name": "夏普比率",
        "category": "finance",
        "inputs": {
            "return1": {"unit": "1/年", "default": 0.12, "min": 0.01, "max": 0.5},
            "return2": {"unit": "1/年", "default": 0.20, "min": 0.01, "max": 0.5},
            "std1": {"unit": "1/√年", "default": 0.18, "min": 0.02, "max": 0.8},
            "std2": {"unit": "1/√年", "default": 0.35, "min": 0.02, "max": 0.8},
            "risk_free_rate": {"unit": "1/年", "default": 0.03, "min": 0.0, "max": 0.1},
            "correlation": {"unit": "无量纲", "default": 0.3, "min": -0.9, "max": 0.9},
        },
        "outputs": ["sharpe_ratio"],
    },
    {
        "model_id": "geometric_brownian",
        "model_name": "几何布朗运动",
        "category": "finance",
        "inputs": {
            "spot_price": {"unit": "元", "default": 100.0, "min": 1.0, "max": 10000.0},
            "drift": {"unit": "1/年", "default": 0.08, "min": -0.2, "max": 0.5},
            "volatility": {"unit": "1/√年", "default": 0.25, "min": 0.05, "max": 1.0},
            "years": {"unit": "年", "default": 2.0, "min": 0.5, "max": 10.0},
        },
        "outputs": ["path1", "path2", "path3"],
    },
    {
        "model_id": "monte_carlo_option",
        "model_name": "蒙特卡洛期权定价",
        "category": "finance",
        "inputs": {
            "spot_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
            "strike_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
            "risk_free_rate": {"unit": "1/年", "default": 0.03, "min": 0.0, "max": 0.2},
            "volatility": {"unit": "1/√年", "default": 0.25, "min": 0.05, "max": 1.0},
            "maturity_years": {"unit": "年", "default": 1.0, "min": 0.1, "max": 10.0},
            "n_max": {"unit": "次", "default": 50000.0, "min": 1000.0, "max": 500000.0},
        },
        "outputs": ["option_price"],
    },
    {
        "model_id": "interest_rate_swap",
        "model_name": "利率互换",
        "category": "finance",
        "inputs": {
            "notional": {"unit": "元", "default": 10000000.0, "min": 100000.0, "max": 1000000000.0},
            "fixed_rate": {"unit": "1/年", "default": 0.04, "min": 0.01, "max": 0.15},
            "years": {"unit": "年", "default": 5.0, "min": 1.0, "max": 30.0},
            "float_min": {"unit": "1/年", "default": 0.01, "min": 0.0, "max": 0.05},
            "float_max": {"unit": "1/年", "default": 0.10, "min": 0.05, "max": 0.2},
        },
        "outputs": ["swap_value"],
    },
    {
        "model_id": "loan_amortization",
        "model_name": "贷款摊销",
        "category": "finance",
        "inputs": {
            "principal": {"unit": "元", "default": 1000000.0, "min": 10000.0, "max": 100000000.0},
            "annual_rate": {"unit": "1/年", "default": 0.045, "min": 0.01, "max": 0.3},
            "months": {"unit": "月", "default": 360.0, "min": 12.0, "max": 600.0},
        },
        "outputs": ["balance"],
    },
    {
        "model_id": "dividend_discount",
        "model_name": "股利贴现",
        "category": "finance",
        "inputs": {
            "dividend": {"unit": "元", "default": 2.0, "min": 0.1, "max": 100.0},
            "required_return": {"unit": "1/年", "default": 0.10, "min": 0.05, "max": 0.3},
            "growth_min": {"unit": "1/年", "default": 0.0, "min": 0.0, "max": 0.05},
            "growth_max": {"unit": "1/年", "default": 0.095, "min": 0.05, "max": 0.15},
        },
        "outputs": ["stock_price"],
    },
    {
        "model_id": "credit_spread",
        "model_name": "信用利差",
        "category": "finance",
        "inputs": {
            "recovery_rate": {"unit": "无量纲", "default": 0.4, "min": 0.0, "max": 0.9},
            "default_prob_min": {"unit": "1/年", "default": 0.001, "min": 0.0001, "max": 0.01},
            "default_prob_max": {"unit": "1/年", "default": 0.3, "min": 0.05, "max": 0.5},
        },
        "outputs": ["credit_spread"],
    },
    {
        "model_id": "gutenberg_richter",
        "model_name": "古登堡-里希特定律",
        "category": "geoscience",
        "inputs": {
            "a_value": {"unit": "无量纲", "default": 6.0, "min": 3.0, "max": 9.0},
            "b_value": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 1.5},
            "magnitude_min": {"unit": "级", "default": 2.0, "min": 0.0, "max": 5.0},
            "magnitude_max": {"unit": "级", "default": 8.0, "min": 5.0, "max": 9.0},
        },
        "outputs": ["log_frequency", "frequency"],
    },
    {
        "model_id": "richter_energy",
        "model_name": "地震能量",
        "category": "geoscience",
        "inputs": {
            "magnitude_min": {"unit": "级", "default": 2.0, "min": 0.0, "max": 5.0},
            "magnitude_max": {"unit": "级", "default": 9.0, "min": 5.0, "max": 9.0},
        },
        "outputs": ["energy_j"],
    },
    {
        "model_id": "seismic_wave_speed",
        "model_name": "地震波速",
        "category": "geoscience",
        "inputs": {
            "bulk_modulus_GPa": {"unit": "GPa", "default": 80.0, "min": 10.0, "max": 200.0},
            "shear_modulus_GPa": {"unit": "GPa", "default": 40.0, "min": 5.0, "max": 150.0},
            "density_min": {"unit": "kg/m³", "default": 2000.0, "min": 1000.0, "max": 3000.0},
            "density_max": {"unit": "kg/m³", "default": 4000.0, "min": 3000.0, "max": 6000.0},
        },
        "outputs": ["p_wave", "s_wave"],
    },
    {
        "model_id": "ocean_floor_subsidence",
        "model_name": "海底沉降",
        "category": "geoscience",
        "inputs": {
            "age_max_myr": {"unit": "百万年", "default": 100.0, "min": 10.0, "max": 180.0},
        },
        "outputs": ["depth_m"],
    },
    {
        "model_id": "geothermal_gradient",
        "model_name": "地温梯度",
        "category": "geoscience",
        "inputs": {
            "surface_temp_C": {"unit": "°C", "default": 15.0, "min": 0.0, "max": 40.0},
            "gradient_C_km": {"unit": "°C/km", "default": 25.0, "min": 5.0, "max": 60.0},
            "depth_max_km": {"unit": "km", "default": 5.0, "min": 1.0, "max": 20.0},
        },
        "outputs": ["temperature_C"],
    },
    {
        "model_id": "groundwater_drawdown",
        "model_name": "地下水位降深",
        "category": "geoscience",
        "inputs": {
            "pumping_rate": {"unit": "m³/天", "default": 1000.0, "min": 100.0, "max": 10000.0},
            "transmissivity": {"unit": "m²/天", "default": 500.0, "min": 10.0, "max": 5000.0},
            "distance_min_m": {"unit": "米", "default": 10.0, "min": 1.0, "max": 100.0},
            "distance_max_m": {"unit": "米", "default": 1000.0, "min": 100.0, "max": 5000.0},
        },
        "outputs": ["drawdown_m"],
    },
    {
        "model_id": "soil_erosion",
        "model_name": "土壤侵蚀",
        "category": "geoscience",
        "inputs": {
            "rainfall_factor": {"unit": "无量纲", "default": 100.0, "min": 10.0, "max": 500.0},
            "erodibility": {"unit": "无量纲", "default": 0.3, "min": 0.05, "max": 0.8},
            "slope_factor_min": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 5.0},
            "slope_factor_max": {"unit": "无量纲", "default": 20.0, "min": 5.0, "max": 100.0},
            "cover_factor": {"unit": "无量纲", "default": 0.5, "min": 0.01, "max": 1.0},
        },
        "outputs": ["erosion_rate"],
    },
    {
        "model_id": "chemical_weathering",
        "model_name": "化学风化",
        "category": "geoscience",
        "inputs": {
            "temp_min_C": {"unit": "°C", "default": 0.0, "min": -10.0, "max": 10.0},
            "temp_max_C": {"unit": "°C", "default": 40.0, "min": 10.0, "max": 60.0},
            "base_rate": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
            "sensitivity": {"unit": "1/°C", "default": 0.08, "min": 0.01, "max": 0.3},
        },
        "outputs": ["weathering_rate"],
    },
    {
        "model_id": "atmospheric_lapse",
        "model_name": "气温直减率",
        "category": "geoscience",
        "inputs": {
            "sea_level_temp_C": {"unit": "°C", "default": 25.0, "min": 0.0, "max": 40.0},
            "lapse_rate": {"unit": "°C/km", "default": 6.5, "min": 3.0, "max": 10.0},
            "altitude_max_km": {"unit": "km", "default": 12.0, "min": 1.0, "max": 20.0},
        },
        "outputs": ["temperature_C"],
    },
    {
        "model_id": "peak_discharge",
        "model_name": "洪峰流量",
        "category": "geoscience",
        "inputs": {
            "runoff_coefficient": {"unit": "无量纲", "default": 0.6, "min": 0.1, "max": 1.0},
            "rainfall_intensity": {"unit": "mm/h", "default": 50.0, "min": 5.0, "max": 200.0},
            "area_min_km2": {"unit": "km²", "default": 1.0, "min": 0.5, "max": 10.0},
            "area_max_km2": {"unit": "km²", "default": 500.0, "min": 10.0, "max": 10000.0},
        },
        "outputs": ["peak_discharge_m3_s"],
    },
    {
        "model_id": "glacier_mass_balance",
        "model_name": "冰川物质平衡",
        "category": "geoscience",
        "inputs": {
            "equilibrium_altitude_m": {"unit": "米", "default": 3000.0, "min": 1000.0, "max": 5000.0},
            "balance_gradient": {"unit": "1/年", "default": 0.005, "min": 0.001, "max": 0.02},
            "altitude_min_m": {"unit": "米", "default": 2000.0, "min": 500.0, "max": 3000.0},
            "altitude_max_m": {"unit": "米", "default": 4000.0, "min": 3000.0, "max": 6000.0},
        },
        "outputs": ["mass_balance"],
    },
    {
        "model_id": "isostatic_rebound",
        "model_name": "冰后回弹",
        "category": "geoscience",
        "inputs": {
            "total_rebound_m": {"unit": "米", "default": 300.0, "min": 10.0, "max": 1000.0},
            "relaxation_time_yr": {"unit": "年", "default": 3000.0, "min": 500.0, "max": 10000.0},
            "years": {"unit": "年", "default": 15000.0, "min": 1000.0, "max": 50000.0},
        },
        "outputs": ["rebound_m"],
    },
    {
        "model_id": "sediment_transport",
        "model_name": "推移质输沙",
        "category": "geoscience",
        "inputs": {
            "velocity_min_m_s": {"unit": "m/s", "default": 0.3, "min": 0.1, "max": 1.0},
            "velocity_max_m_s": {"unit": "m/s", "default": 2.0, "min": 1.0, "max": 5.0},
            "coefficient": {"unit": "无量纲", "default": 0.01, "min": 0.001, "max": 0.1},
            "exponent": {"unit": "无量纲", "default": 4.0, "min": 2.0, "max": 6.0},
        },
        "outputs": ["sediment_rate"],
    },
    {
        "model_id": "aquifer_recharge",
        "model_name": "含水层补给",
        "category": "geoscience",
        "inputs": {
            "rainfall_min_mm": {"unit": "mm", "default": 100.0, "min": 10.0, "max": 500.0},
            "rainfall_max_mm": {"unit": "mm", "default": 2000.0, "min": 500.0, "max": 5000.0},
            "infiltration_coefficient": {"unit": "无量纲", "default": 0.25, "min": 0.05, "max": 0.8},
        },
        "outputs": ["recharge_mm"],
    },
    {
        "model_id": "magma_cooling",
        "model_name": "岩浆冷却",
        "category": "geoscience",
        "inputs": {
            "thickness_min_m": {"unit": "米", "default": 10.0, "min": 1.0, "max": 100.0},
            "thickness_max_m": {"unit": "米", "default": 1000.0, "min": 100.0, "max": 10000.0},
            "diffusivity": {"unit": "m²/s", "default": 1e-6, "min": 1e-7, "max": 1e-5},
        },
        "outputs": ["cooling_time_years"],
    },
    {
        "model_id": "isotope_fractionation",
        "model_name": "氧同位素分馏",
        "category": "geoscience",
        "inputs": {
            "temp_min_C": {"unit": "°C", "default": 0.0, "min": -10.0, "max": 10.0},
            "temp_max_C": {"unit": "°C", "default": 30.0, "min": 10.0, "max": 50.0},
        },
        "outputs": ["delta_18O"],
    },
    {
        "model_id": "orbital_velocity",
        "model_name": "轨道速度",
        "category": "astronomy",
        "inputs": {
            "central_mass": {"unit": "kg", "default": 1.989e30, "min": 1e22, "max": 1e42},
            "radius_min_au": {"unit": "AU", "default": 0.1, "min": 0.01, "max": 1.0},
            "radius_max_au": {"unit": "AU", "default": 50.0, "min": 1.0, "max": 500.0},
        },
        "outputs": ["velocity_km_s"],
    },
    {
        "model_id": "hill_sphere",
        "model_name": "希尔球",
        "category": "astronomy",
        "inputs": {
            "semi_major_au": {"unit": "AU", "default": 1.0, "min": 0.1, "max": 100.0},
            "mass_ratio_min": {"unit": "无量纲", "default": 1e-6, "min": 1e-9, "max": 1e-4},
            "mass_ratio_max": {"unit": "无量纲", "default": 0.01, "min": 0.001, "max": 0.1},
        },
        "outputs": ["hill_radius_au"],
    },
    {
        "model_id": "stellar_magnitude",
        "model_name": "视星等",
        "category": "astronomy",
        "inputs": {
            "absolute_magnitude": {"unit": "等", "default": 4.8, "min": -10.0, "max": 15.0},
            "distance_min_pc": {"unit": "pc", "default": 1.0, "min": 0.1, "max": 10.0},
            "distance_max_pc": {"unit": "pc", "default": 10000.0, "min": 100.0, "max": 100000.0},
        },
        "outputs": ["apparent_magnitude"],
    },
    {
        "model_id": "parallax_distance",
        "model_name": "视差测距",
        "category": "astronomy",
        "inputs": {
            "parallax_min": {"unit": "角秒", "default": 0.001, "min": 0.0001, "max": 0.01},
            "parallax_max": {"unit": "角秒", "default": 1.0, "min": 0.01, "max": 2.0},
        },
        "outputs": ["distance_pc"],
    },
    {
        "model_id": "hr_main_sequence",
        "model_name": "主序星质光关系",
        "category": "astronomy",
        "inputs": {
            "mass_min": {"unit": "M☉", "default": 0.5, "min": 0.1, "max": 1.0},
            "mass_max": {"unit": "M☉", "default": 30.0, "min": 1.0, "max": 100.0},
        },
        "outputs": ["luminosity"],
    },
    {
        "model_id": "stellar_lifetime",
        "model_name": "恒星寿命",
        "category": "astronomy",
        "inputs": {
            "mass_min": {"unit": "M☉", "default": 0.5, "min": 0.1, "max": 1.0},
            "mass_max": {"unit": "M☉", "default": 30.0, "min": 1.0, "max": 100.0},
        },
        "outputs": ["lifetime_gyr"],
    },
    {
        "model_id": "schwarzschild_radius",
        "model_name": "史瓦西半径",
        "category": "astronomy",
        "inputs": {
            "mass_min_solar": {"unit": "M☉", "default": 1.0, "min": 0.1, "max": 10.0},
            "mass_max_solar": {"unit": "M☉", "default": 1e9, "min": 1e4, "max": 1e10},
        },
        "outputs": ["schwarzschild_km"],
    },
    {
        "model_id": "hubble_law",
        "model_name": "哈勃定律",
        "category": "astronomy",
        "inputs": {
            "hubble_constant": {"unit": "km/s/Mpc", "default": 70.0, "min": 50.0, "max": 100.0},
            "distance_max_mpc": {"unit": "Mpc", "default": 500.0, "min": 10.0, "max": 5000.0},
        },
        "outputs": ["velocity_km_s"],
    },
    {
        "model_id": "cosmological_redshift",
        "model_name": "宇宙学红移",
        "category": "astronomy",
        "inputs": {
            "velocity_min_km_s": {"unit": "km/s", "default": 1000.0, "min": 100.0, "max": 10000.0},
            "velocity_max_km_s": {"unit": "km/s", "default": 200000.0, "min": 10000.0, "max": 250000.0},
        },
        "outputs": ["redshift_z"],
    },
    {
        "model_id": "scale_factor",
        "model_name": "宇宙尺度因子",
        "category": "astronomy",
        "inputs": {
            "years_gyr": {"unit": "十亿年", "default": 13.8, "min": 5.0, "max": 30.0},
        },
        "outputs": ["scale_factor"],
    },
    {
        "model_id": "roche_limit",
        "model_name": "洛希极限",
        "category": "astronomy",
        "inputs": {
            "planet_radius_km": {"unit": "km", "default": 6371.0, "min": 1000.0, "max": 100000.0},
            "density_ratio_min": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 1.0},
            "density_ratio_max": {"unit": "无量纲", "default": 5.0, "min": 1.0, "max": 10.0},
        },
        "outputs": ["roche_limit_km"],
    },
    {
        "model_id": "tidal_force",
        "model_name": "潮汐力",
        "category": "astronomy",
        "inputs": {
            "distance_min_km": {"unit": "km", "default": 10000.0, "min": 1000.0, "max": 50000.0},
            "distance_max_km": {"unit": "km", "default": 100000.0, "min": 50000.0, "max": 1000000.0},
        },
        "outputs": ["tidal_force"],
    },
    {
        "model_id": "synodic_period",
        "model_name": "会合周期",
        "category": "astronomy",
        "inputs": {
            "inner_period_days": {"unit": "天", "default": 365.25, "min": 10.0, "max": 1000.0},
            "outer_min_days": {"unit": "天", "default": 400.0, "min": 100.0, "max": 1000.0},
            "outer_max_days": {"unit": "天", "default": 2000.0, "min": 1000.0, "max": 10000.0},
        },
        "outputs": ["synodic_period_days"],
    },
    {
        "model_id": "habitable_zone",
        "model_name": "宜居带",
        "category": "astronomy",
        "inputs": {
            "luminosity_min": {"unit": "L☉", "default": 0.1, "min": 0.01, "max": 1.0},
            "luminosity_max": {"unit": "L☉", "default": 5.0, "min": 1.0, "max": 20.0},
        },
        "outputs": ["inner_edge_au", "outer_edge_au"],
    },
    {
        "model_id": "radial_velocity_method",
        "model_name": "视向速度法",
        "category": "astronomy",
        "inputs": {
            "planet_mass_min": {"unit": "木星质量", "default": 0.1, "min": 0.01, "max": 1.0},
            "planet_mass_max": {"unit": "木星质量", "default": 10.0, "min": 1.0, "max": 20.0},
            "star_mass": {"unit": "M☉", "default": 1.0, "min": 0.1, "max": 3.0},
            "orbital_period_days": {"unit": "天", "default": 365.25, "min": 1.0, "max": 36525.0},
        },
        "outputs": ["rv_amplitude_m_s"],
    },
    {
        "model_id": "supernova_light_curve",
        "model_name": "超新星光变曲线",
        "category": "astronomy",
        "inputs": {
            "peak_luminosity": {"unit": "无量纲", "default": 1e9, "min": 1e6, "max": 1e12},
            "decay_rate": {"unit": "1/天", "default": 0.05, "min": 0.01, "max": 0.2},
            "days": {"unit": "天", "default": 200.0, "min": 20.0, "max": 500.0},
        },
        "outputs": ["luminosity"],
    },
    {
        "model_id": "prospect_theory",
        "model_name": "前景理论",
        "category": "psychology",
        "inputs": {
            "alpha": {"unit": "无量纲", "default": 0.88, "min": 0.5, "max": 1.0},
            "loss_aversion": {"unit": "无量纲", "default": 2.25, "min": 1.0, "max": 4.0},
            "outcome_min": {"unit": "元", "default": -100.0, "min": -1000.0, "max": 0.0},
            "outcome_max": {"unit": "元", "default": 100.0, "min": 0.0, "max": 1000.0},
        },
        "outputs": ["subjective_value"],
    },
    {
        "model_id": "probability_weighting",
        "model_name": "概率加权",
        "category": "psychology",
        "inputs": {
            "weight_gamma": {"unit": "无量纲", "default": 0.65, "min": 0.3, "max": 1.0},
        },
        "outputs": ["weighted", "linear"],
    },
    {
        "model_id": "loss_aversion",
        "model_name": "损失厌恶",
        "category": "psychology",
        "inputs": {
            "lambda_min": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 2.0},
            "lambda_max": {"unit": "无量纲", "default": 4.0, "min": 2.0, "max": 6.0},
            "gain_amount": {"unit": "元", "default": 100.0, "min": 10.0, "max": 10000.0},
        },
        "outputs": ["acceptance_rate"],
    },
    {
        "model_id": "delay_discounting",
        "model_name": "延迟折扣",
        "category": "psychology",
        "inputs": {
            "discount_rate": {"unit": "1/天", "default": 0.05, "min": 0.001, "max": 0.5},
            "delay_max_days": {"unit": "天", "default": 365.0, "min": 10.0, "max": 3650.0},
        },
        "outputs": ["subjective_value"],
    },
    {
        "model_id": "weber_fechner",
        "model_name": "韦伯-费希纳定律",
        "category": "psychology",
        "inputs": {
            "stimulus_min": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
            "stimulus_max": {"unit": "无量纲", "default": 1000.0, "min": 100.0, "max": 100000.0},
            "k_constant": {"unit": "无量纲", "default": 10.0, "min": 1.0, "max": 50.0},
        },
        "outputs": ["perception"],
    },
    {
        "model_id": "stevens_power_law",
        "model_name": "史蒂文斯幂定律",
        "category": "psychology",
        "inputs": {
            "stimulus_max": {"unit": "无量纲", "default": 100.0, "min": 10.0, "max": 1000.0},
            "exponent": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 2.0},
            "k_constant": {"unit": "无量纲", "default": 2.0, "min": 0.5, "max": 10.0},
        },
        "outputs": ["perception"],
    },
    {
        "model_id": "ebbinghaus_forgetting",
        "model_name": "艾宾浩斯遗忘曲线",
        "category": "psychology",
        "inputs": {
            "memory_strength": {"unit": "天", "default": 10.0, "min": 1.0, "max": 100.0},
            "days": {"unit": "天", "default": 30.0, "min": 5.0, "max": 365.0},
        },
        "outputs": ["retention"],
    },
    {
        "model_id": "learning_curve",
        "model_name": "学习曲线",
        "category": "psychology",
        "inputs": {
            "trials": {"unit": "次", "default": 50.0, "min": 10.0, "max": 500.0},
            "learning_rate": {"unit": "1/次", "default": 0.3, "min": 0.01, "max": 1.0},
            "asymptote": {"unit": "无量纲", "default": 100.0, "min": 10.0, "max": 1000.0},
        },
        "outputs": ["performance"],
    },
    {
        "model_id": "signal_detection",
        "model_name": "信号检测论",
        "category": "psychology",
        "inputs": {
            "d_prime": {"unit": "无量纲", "default": 1.5, "min": 0.0, "max": 4.0},
        },
        "outputs": ["hit_rate"],
    },
    {
        "model_id": "anchoring_effect",
        "model_name": "锚定效应",
        "category": "psychology",
        "inputs": {
            "anchor_min": {"unit": "元", "default": 0.0, "min": 0.0, "max": 100.0},
            "anchor_max": {"unit": "元", "default": 200.0, "min": 100.0, "max": 1000.0},
            "true_value": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
            "anchor_weight": {"unit": "无量纲", "default": 0.5, "min": 0.0, "max": 1.0},
        },
        "outputs": ["estimate", "true_value"],
    },
    {
        "model_id": "cognitive_load",
        "model_name": "认知负荷",
        "category": "psychology",
        "inputs": {
            "load_max": {"unit": "无量纲", "default": 10.0, "min": 2.0, "max": 20.0},
            "capacity": {"unit": "无量纲", "default": 5.0, "min": 1.0, "max": 15.0},
        },
        "outputs": ["performance"],
    },
    {
        "model_id": "risk_perception",
        "model_name": "风险感知",
        "category": "psychology",
        "inputs": {
            "actual_min": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 1.0},
            "actual_max": {"unit": "无量纲", "default": 10.0, "min": 1.0, "max": 100.0},
            "alpha": {"unit": "无量纲", "default": 0.7, "min": 0.3, "max": 1.2},
        },
        "outputs": ["perceived_risk"],
    },
    {
        "model_id": "framing_effect",
        "model_name": "框架效应",
        "category": "psychology",
        "inputs": {
            "gain_frame_share": {"unit": "无量纲", "default": 0.72, "min": 0.3, "max": 0.95},
            "loss_frame_share": {"unit": "无量纲", "default": 0.28, "min": 0.05, "max": 0.7},
        },
        "outputs": ["gain_frame", "loss_frame"],
    },
    {
        "model_id": "stroop_effect",
        "model_name": "斯特鲁普效应",
        "category": "psychology",
        "inputs": {
            "interference_max": {"unit": "%", "default": 100.0, "min": 10.0, "max": 200.0},
            "base_reaction_time": {"unit": "ms", "default": 400.0, "min": 100.0, "max": 1000.0},
        },
        "outputs": ["reaction_time_ms"],
    },
    {
        "model_id": "working_memory",
        "model_name": "工作记忆容量",
        "category": "psychology",
        "inputs": {
            "list_max": {"unit": "项", "default": 15.0, "min": 5.0, "max": 30.0},
            "capacity": {"unit": "项", "default": 7.0, "min": 3.0, "max": 12.0},
        },
        "outputs": ["recall_accuracy"],
    },
    {
        "model_id": "emotional_contagion",
        "model_name": "情绪传染",
        "category": "psychology",
        "inputs": {
            "transmission_rate": {"unit": "1/步", "default": 0.3, "min": 0.05, "max": 1.0},
            "initial_positive": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 0.5},
            "steps": {"unit": "步", "default": 50.0, "min": 10.0, "max": 200.0},
        },
        "outputs": ["positive_fraction"],
    },
]

# ---------------------------------------------------------------- standalone models

def _series_meta(x_label: str, series: list, extra: dict = None) -> dict:
    meta = {"x_label": x_label, "series": series}
    if extra:
        meta.update(extra)
    return meta


def adapter_climate_balance(params: dict):
    """零维气候辐射平衡：T = ((S(1-a)/4 + F)/sigma)^(1/4)，扫描反照率。"""
    solar = float(params.get("solar_constant", 1361.0))
    a_min = float(params.get("albedo_min", 0.1))
    a_max = float(params.get("albedo_max", 0.7))
    forcing = float(params.get("greenhouse_forcing", 150.0))
    sigma = 5.670374419e-8
    n = 60
    points = []
    for i in range(n):
        albedo = a_min + (a_max - a_min) * i / (n - 1)
        absorbed = solar * (1.0 - albedo) / 4.0
        temperature = ((absorbed + forcing) / sigma) ** 0.25
        points.append({"albedo": albedo, "temperature_K": temperature})
    return points, _series_meta("反照率", [{"key": "temperature_K", "label": "地表平衡温度 (K)", "unit": "K"}])


def adapter_ecosystem_logistic(params: dict):
    """逻辑斯蒂种群增长：N(t) = K / (1 + (K-N0)/N0 * e^(-rt))。"""
    r = float(params.get("growth_rate", 0.15))
    k = float(params.get("carrying_capacity", 1000.0))
    n0 = float(params.get("initial_population", 50.0))
    days = float(params.get("days", 100.0))
    n = 100
    points = []
    for i in range(n):
        t = days * i / (n - 1)
        population = k / (1.0 + (k - n0) / n0 * math.exp(-r * t))
        points.append({"t_day": t, "population": population})
    return points, _series_meta("时间 (天)", [{"key": "population", "label": "种群数量 (只)", "unit": "只"}])


def adapter_fluid_pipe(params: dict):
    """哈根-泊肃叶层流圆管：Q = pi*dp*r^4/(8*mu*L)，扫描管径。"""
    dp = float(params.get("pressure_drop", 100000.0))
    length = float(params.get("pipe_length", 100.0))
    viscosity = float(params.get("viscosity", 0.001))
    d_min = float(params.get("diameter_min", 0.01))
    d_max = float(params.get("diameter_max", 0.2))
    n = 60
    points = []
    for i in range(n):
        diameter = d_min + (d_max - d_min) * i / (n - 1)
        flow = math.pi * dp * (diameter / 2.0) ** 4 / (8.0 * viscosity * length)
        points.append({"diameter_m": diameter, "flow_rate_m3_s": flow})
    return points, _series_meta("管径 (m)", [{"key": "flow_rate_m3_s", "label": "体积流量 (m³/s)", "unit": "m³/s"}])


def adapter_aero_liftdrag(params: dict):
    """翼型升阻力：L = 0.5*rho*v^2*S*Cl(a)，D = 0.5*rho*v^2*S*Cd(a)，扫描迎角。"""
    rho = float(params.get("air_density", 1.225))
    speed = float(params.get("airspeed", 60.0))
    area = float(params.get("wing_area", 20.0))
    cl_slope = float(params.get("lift_slope", 0.1))
    cd0 = float(params.get("zero_lift_cd", 0.02))
    n = 61
    points = []
    for i in range(n):
        aoa = -10.0 + 30.0 * i / (n - 1)
        cl = cl_slope * aoa
        cd = cd0 + 0.012 * cl * cl
        qdyn = 0.5 * rho * speed * speed
        points.append({"aoa_deg": aoa, "lift_N": qdyn * area * cl, "drag_N": qdyn * area * cd})
    return points, _series_meta("迎角 (度)", [
        {"key": "lift_N", "label": "升力 (N)", "unit": "N"},
        {"key": "drag_N", "label": "阻力 (N)", "unit": "N"},
    ])


def adapter_circuit_rc(params: dict):
    """RC 电路放电：V(t) = V0 * e^(-t/(RC))。"""
    resistance = float(params.get("resistance", 1000.0))
    capacitance = float(params.get("capacitance", 0.0001))
    v0 = float(params.get("initial_voltage", 12.0))
    duration = float(params.get("duration_s", 1.0))
    n = 100
    points = []
    for i in range(n):
        t = duration * i / (n - 1)
        voltage = v0 * math.exp(-t / (resistance * capacitance))
        points.append({"t_s": t, "voltage_V": voltage})
    return points, _series_meta("时间 (s)", [{"key": "voltage_V", "label": "电容电压 (V)", "unit": "V"}])


# ---------------------------------------------------------------- 航天补充

def adapter_hohmann_transfer(params: dict):
    """霍曼转移：两圆轨道间最小能量转移的总 Δv，扫描目标轨道高度。"""
    r1 = 6378.137 + float(params.get("start_altitude_km", 400.0))
    alt_min = float(params.get("target_alt_min_km", 500.0))
    alt_max = float(params.get("target_alt_max_km", 36000.0))
    mu = 398600.4415
    n = 60
    points = []
    for i in range(n):
        alt = alt_min + (alt_max - alt_min) * i / (n - 1)
        r2 = 6378.137 + alt
        v1 = math.sqrt(mu / r1)
        dv = v1 * (math.sqrt(2.0 * r2 / (r1 + r2)) - 1.0) \
            + math.sqrt(mu / r2) * (1.0 - math.sqrt(2.0 * r1 / (r1 + r2)))
        points.append({"target_alt_km": alt, "delta_v_kms": dv})
    return points, _series_meta("目标轨道高度 (km)", [{"key": "delta_v_kms", "label": "总速度增量 Δv (km/s)", "unit": "km/s"}])


def adapter_rocket_equation(params: dict):
    """齐奥尔科夫斯基火箭方程：Δv = Isp·g0·ln(m0/mf)，扫描质量比。"""
    isp = float(params.get("specific_impulse_s", 300.0))
    ratio_min = float(params.get("mass_ratio_min", 2.0))
    ratio_max = float(params.get("mass_ratio_max", 30.0))
    g0 = 9.80665
    n = 60
    points = []
    for i in range(n):
        ratio = ratio_min + (ratio_max - ratio_min) * i / (n - 1)
        dv = isp * g0 * math.log(ratio) / 1000.0
        points.append({"mass_ratio": ratio, "delta_v_kms": dv})
    return points, _series_meta("质量比 m0/mf", [{"key": "delta_v_kms", "label": "速度增量 Δv (km/s)", "unit": "km/s"}])


def adapter_entry_heating(params: dict):
    """再入气动加热：Sutton-Graves 驻点热流 q = 1.83e-4·sqrt(rho/rn)·v^3，扫描高度。"""
    velocity = float(params.get("velocity_km_s", 7.8))
    nose_radius = float(params.get("nose_radius_m", 0.5))
    alt_min = float(params.get("alt_min_km", 60.0))
    alt_max = float(params.get("alt_max_km", 110.0))
    rho0 = 1.225
    h_scale = 8.5
    n = 60
    points = []
    for i in range(n):
        alt = alt_min + (alt_max - alt_min) * i / (n - 1)
        rho = rho0 * math.exp(-alt / h_scale)
        q = 1.83e-4 * math.sqrt(rho / nose_radius) * (velocity * 1000.0) ** 3
        points.append({"alt_km": alt, "heat_flux_W_m2": q})
    return points, _series_meta("高度 (km)", [{"key": "heat_flux_W_m2", "label": "驻点热流密度 (W/m²)", "unit": "W/m²"}])


# ---------------------------------------------------------------- 气候补充

def adapter_greenhouse_forcing(params: dict):
    """温室效应：F = 5.35·ln(C/C0)，ΔT = λ·F，扫描 CO2 浓度。"""
    co2_min = float(params.get("co2_min_ppm", 280.0))
    co2_max = float(params.get("co2_max_ppm", 1200.0))
    sensitivity = float(params.get("climate_sensitivity_K", 3.0))
    c0 = 280.0
    f2x = 5.35 * math.log(2.0)
    n = 60
    points = []
    for i in range(n):
        co2 = co2_min + (co2_max - co2_min) * i / (n - 1)
        forcing = 5.35 * math.log(co2 / c0)
        dt = sensitivity * forcing / f2x
        points.append({"co2_ppm": co2, "forcing_W_m2": forcing, "warming_K": dt})
    return points, _series_meta("CO2 浓度 (ppm)", [
        {"key": "forcing_W_m2", "label": "辐射强迫 (W/m²)", "unit": "W/m²"},
        {"key": "warming_K", "label": "全球增温 (K)", "unit": "K"},
    ])


def adapter_cloud_albedo(params: dict):
    """云层反照效应：混合反照率 a = f·ac+(1-f)·ag → 辐射平衡温度，扫描云量。"""
    solar = float(params.get("solar_constant", 1361.0))
    cloud_albedo = float(params.get("cloud_albedo", 0.55))
    ground_albedo = float(params.get("ground_albedo", 0.1))
    greenhouse = float(params.get("greenhouse_forcing", 150.0))
    sigma = 5.670374419e-8
    n = 60
    points = []
    for i in range(n):
        f = i / (n - 1)
        albedo = f * cloud_albedo + (1.0 - f) * ground_albedo
        absorbed = solar * (1.0 - albedo) / 4.0
        temperature = ((absorbed + greenhouse) / sigma) ** 0.25
        points.append({"cloud_fraction": f, "temperature_K": temperature})
    return points, _series_meta("云量 (0~1)", [{"key": "temperature_K", "label": "地表平衡温度 (K)", "unit": "K"}])


def adapter_enso_recharge(params: dict):
    """ENSO 充放电振子（Jin 1997 简化线性型）：dT/dt=aT+bh, dh/dt=cT+dh。"""
    a = float(params.get("growth_rate", 0.05))
    b = float(params.get("coupling", 0.17))
    c = float(params.get("feedback", -0.1))
    d = float(params.get("damping", -0.05))
    months = float(params.get("months", 240.0))
    dt = 0.1
    n = int(months / dt)
    t_val = 0.2
    h_val = 0.0
    points = []
    for i in range(n):
        if i % 5 == 0:
            points.append({"t_month": round(i * dt, 2), "sst_anomaly_K": t_val, "heat_content": h_val})
        t_val += (a * t_val + b * h_val) * dt
        h_val += (c * t_val + d * h_val) * dt
    return points, _series_meta("时间 (月)", [
        {"key": "sst_anomaly_K", "label": "赤道海温异常 (K)", "unit": "K"},
        {"key": "heat_content", "label": "热含量异常 (无量纲)", "unit": "1"},
    ])


def _saturation_vapor_pressure(temp_k: float) -> float:
    """Magnus 公式饱和水汽压 (Pa)，temp_k 为开尔文。"""
    t_c = temp_k - 273.15
    return 611.2 * math.exp(17.67 * t_c / (t_c + 243.5))


def adapter_cyclone_mpi(params: dict):
    """热带气旋最大潜在强度（Emanuel MPI 简化式）：扫描海表温度。"""
    sst_min = float(params.get("sst_min_C", 26.0))
    sst_max = float(params.get("sst_max_C", 32.0))
    rel_humidity = float(params.get("relative_humidity", 0.8))
    t_out = float(params.get("outflow_temp_K", 200.0))
    ck_cd = float(params.get("ck_cd_ratio", 0.8))
    cp = 1005.0
    lv = 2.5e6
    p0 = 100000.0
    n = 40
    points = []
    for i in range(n):
        ts = 273.15 + sst_min + (sst_max - sst_min) * i / (n - 1)
        ta = ts - 4.0
        qs_s = 0.622 * _saturation_vapor_pressure(ts) / p0
        qs_a = 0.622 * _saturation_vapor_pressure(ta) / p0
        enthalpy_diff = cp * (ts - ta) + lv * (qs_s - rel_humidity * qs_a)
        vmax = math.sqrt(ck_cd * (ts - t_out) / t_out * enthalpy_diff)
        points.append({"sst_C": ts - 273.15, "max_wind_m_s": vmax})
    return points, _series_meta("海表温度 (℃)", [{"key": "max_wind_m_s", "label": "最大潜在风速 (m/s)", "unit": "m/s"}])


def adapter_sea_level_rise(params: dict):
    """海平面上升：海水热膨胀 Δh = α·ΔT·d，扫描全球温升。"""
    delta_t_max = float(params.get("warming_max_K", 5.0))
    ocean_depth = float(params.get("ocean_depth_m", 3700.0))
    alpha = float(params.get("expansion_coeff", 0.000214))
    n = 50
    points = []
    for i in range(n):
        dt = delta_t_max * i / (n - 1)
        rise = alpha * dt * ocean_depth
        points.append({"warming_K": dt, "sea_level_rise_m": rise})
    return points, _series_meta("全球温升 (K)", [{"key": "sea_level_rise_m", "label": "海平面上升 (m)", "unit": "m"}])


# ---------------------------------------------------------------- 生态补充

def adapter_lotka_volterra(params: dict):
    """Lotka-Volterra 捕食者-猎物模型，欧拉数值积分。"""
    alpha = float(params.get("prey_growth", 0.1))
    beta = float(params.get("predation", 0.02))
    delta = float(params.get("predator_efficiency", 0.01))
    gamma = float(params.get("predator_death", 0.1))
    prey = float(params.get("prey0", 40.0))
    pred = float(params.get("predator0", 9.0))
    months = float(params.get("months", 200.0))
    dt = 0.05
    n = int(months / dt)
    points = []
    for i in range(n):
        if i % 4 == 0:
            points.append({"t_month": round(i * dt, 2), "prey": prey, "predator": pred})
        prey += (alpha * prey - beta * prey * pred) * dt
        pred += (delta * prey * pred - gamma * pred) * dt
        prey = max(0.0, min(prey, 1e12))
        pred = max(0.0, min(pred, 1e12))
    return points, _series_meta("时间 (月)", [
        {"key": "prey", "label": "猎物数量 (只)", "unit": "只"},
        {"key": "predator", "label": "捕食者数量 (只)", "unit": "只"},
    ])


def adapter_competition_two(params: dict):
    """两种群竞争模型（Lotka-Volterra 竞争型），欧拉积分。"""
    r1 = float(params.get("r1", 0.5))
    r2 = float(params.get("r2", 0.4))
    k1 = float(params.get("k1", 100.0))
    k2 = float(params.get("k2", 80.0))
    a12 = float(params.get("competition_1_on_2", 0.6))
    a21 = float(params.get("competition_2_on_1", 0.7))
    n1 = float(params.get("n1_0", 10.0))
    n2 = float(params.get("n2_0", 10.0))
    months = float(params.get("months", 60.0))
    dt = 0.05
    n = int(months / dt)
    points = []
    for i in range(n):
        if i % 4 == 0:
            points.append({"t_month": round(i * dt, 2), "species_1": n1, "species_2": n2})
        n1 += r1 * n1 * (1.0 - (n1 + a21 * n2) / k1) * dt
        n2 += r2 * n2 * (1.0 - (n2 + a12 * n1) / k2) * dt
    return points, _series_meta("时间 (月)", [
        {"key": "species_1", "label": "物种 1 数量", "unit": "只"},
        {"key": "species_2", "label": "物种 2 数量", "unit": "只"},
    ])


def adapter_sir_epidemic(params: dict):
    """SIR 传染病模型：dS=-βSI/N, dI=βSI/N-γI, dR=γI，欧拉积分。"""
    beta = float(params.get("beta", 0.3))
    gamma = float(params.get("gamma", 0.1))
    n_pop = float(params.get("population", 10000.0))
    i0 = float(params.get("initial_infected", 10.0))
    days = float(params.get("days", 150.0))
    dt = 0.1
    s = n_pop - i0
    i = i0
    r = 0.0
    n = int(days / dt)
    points = []
    for k in range(n):
        if k % 5 == 0:
            points.append({"t_day": round(k * dt, 2), "susceptible": s, "infected": i, "recovered": r})
        s += -beta * s * i / n_pop * dt
        i += (beta * s * i / n_pop - gamma * i) * dt
        r += gamma * i * dt
    return points, _series_meta("时间 (天)", [
        {"key": "susceptible", "label": "易感者 (人)", "unit": "人"},
        {"key": "infected", "label": "感染者 (人)", "unit": "人"},
        {"key": "recovered", "label": "康复者 (人)", "unit": "人"},
    ])


def adapter_trophic_pyramid(params: dict):
    """营养级能量金字塔：每级能量约为上一级的 10%。"""
    levels = int(params.get("levels", 6))
    base_energy = float(params.get("base_energy_kj", 10000.0))
    efficiency = float(params.get("transfer_efficiency", 0.1))
    points = []
    energy = base_energy
    for level in range(1, levels + 1):
        points.append({"trophic_level": level, "energy_kj": energy})
        energy *= efficiency
    return points, _series_meta("营养级", [{"key": "energy_kj", "label": "能量 (kJ)", "unit": "kJ"}])


# ---------------------------------------------------------------- 流体补充

def adapter_reynolds_number(params: dict):
    """雷诺数 Re = ρvD/μ，层流/湍流判据，扫描流速。"""
    rho = float(params.get("density", 998.0))
    diameter = float(params.get("diameter_m", 0.05))
    viscosity = float(params.get("viscosity", 0.001))
    v_min = float(params.get("velocity_min", 0.01))
    v_max = float(params.get("velocity_max", 2.0))
    n = 60
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        re = rho * v * diameter / viscosity
        points.append({"velocity_m_s": v, "reynolds": re})
    return points, _series_meta("流速 (m/s)", [{"key": "reynolds", "label": "雷诺数 Re", "unit": "1"}])


def adapter_bernoulli_flow(params: dict):
    """伯努利方程：动压 0.5ρv²，扫描流速。"""
    rho = float(params.get("density", 1.225))
    v_min = float(params.get("velocity_min", 5.0))
    v_max = float(params.get("velocity_max", 100.0))
    n = 60
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        points.append({"velocity_m_s": v, "dynamic_pressure_Pa": 0.5 * rho * v * v})
    return points, _series_meta("流速 (m/s)", [{"key": "dynamic_pressure_Pa", "label": "动压 (Pa)", "unit": "Pa"}])


def adapter_boundary_layer(params: dict):
    """平板层流边界层厚度（Blasius）：δ ≈ 5·sqrt(νx/U)，扫描板长。"""
    velocity = float(params.get("free_stream_m_s", 10.0))
    nu = float(params.get("kinematic_viscosity", 1.5e-5))
    x_max = float(params.get("plate_length_m", 2.0))
    n = 60
    points = []
    for i in range(n):
        x = 0.01 + (x_max - 0.01) * i / (n - 1)
        delta = 5.0 * math.sqrt(nu * x / velocity)
        points.append({"x_m": x, "delta_m": delta})
    return points, _series_meta("距前缘距离 (m)", [{"key": "delta_m", "label": "边界层厚度 (m)", "unit": "m"}])


def adapter_darcy_friction(params: dict):
    """达西-魏斯巴赫沿程损失：hf = f·(L/D)·v²/(2g)，f 用 Haaland 近似，扫描流速。"""
    length = float(params.get("pipe_length_m", 100.0))
    diameter = float(params.get("diameter_m", 0.1))
    roughness = float(params.get("roughness_m", 0.00015))
    rho = float(params.get("density", 998.0))
    viscosity = float(params.get("viscosity", 0.001))
    v_min = float(params.get("velocity_min", 0.1))
    v_max = float(params.get("velocity_max", 5.0))
    g = 9.80665
    n = 60
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        re = rho * v * diameter / viscosity
        f = 0.25 / (math.log10(roughness / (3.7 * diameter) + 5.74 / (re ** 0.9))) ** 2 if re > 0 else 0.0
        head_loss = f * (length / diameter) * v * v / (2.0 * g)
        points.append({"velocity_m_s": v, "head_loss_m": head_loss})
    return points, _series_meta("流速 (m/s)", [{"key": "head_loss_m", "label": "沿程水头损失 (m)", "unit": "m"}])


def adapter_cylinder_drag(params: dict):
    """圆柱绕流阻力：White 阻力系数关联式 F = 0.5ρv²·Cd·A，扫描流速。"""
    diameter = float(params.get("diameter_m", 0.1))
    rho = float(params.get("density", 1.225))
    viscosity = float(params.get("viscosity", 1.8e-5))
    v_min = float(params.get("velocity_min", 0.1))
    v_max = float(params.get("velocity_max", 40.0))
    n = 60
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        re = rho * v * diameter / viscosity
        if re <= 0:
            cd = 0.0
        elif re < 2.0e5:
            cd = 24.0 / re + 6.0 / (1.0 + math.sqrt(re)) + 0.4
        else:
            cd = 0.25
        drag = 0.5 * rho * v * v * cd * (diameter * 1.0)
        points.append({"velocity_m_s": v, "drag_N": drag})
    return points, _series_meta("流速 (m/s)", [{"key": "drag_N", "label": "单位长度阻力 (N/m)", "unit": "N/m"}])


# ---------------------------------------------------------------- 空气动力补充

def adapter_isa_atmosphere(params: dict):
    """国际标准大气 ISA（对流层 0~11km + 平流层近似），扫描高度。"""
    alt_max = float(params.get("altitude_max_km", 20.0))
    t0 = 288.15
    p0 = 101325.0
    rho0 = 1.225
    lapse = 0.0065
    r_gas = 287.05
    g = 9.80665
    n = 80
    points = []
    for i in range(n):
        h = alt_max * i / (n - 1) * 1000.0
        if h <= 11000.0:
            t = t0 - lapse * h
            p = p0 * (1.0 - lapse * h / t0) ** (g / (lapse * r_gas))
        else:
            t = 216.65
            p11 = p0 * (1.0 - lapse * 11000.0 / t0) ** (g / (lapse * r_gas))
            p = p11 * math.exp(-g * (h - 11000.0) / (r_gas * t))
        rho = p / (r_gas * t)
        points.append({"alt_km": h / 1000.0, "temperature_K": t, "pressure_Pa": p, "density_kg_m3": rho})
    return points, _series_meta("高度 (km)", [
        {"key": "temperature_K", "label": "温度 (K)", "unit": "K"},
        {"key": "pressure_Pa", "label": "气压 (Pa)", "unit": "Pa"},
        {"key": "density_kg_m3", "label": "密度 (kg/m³)", "unit": "kg/m³"},
    ])


def adapter_induced_drag(params: dict):
    """诱导阻力：Cdi = CL²/(π·e·AR)，扫描升力系数。"""
    rho = float(params.get("density", 1.225))
    speed = float(params.get("airspeed", 60.0))
    area = float(params.get("wing_area", 20.0))
    aspect_ratio = float(params.get("aspect_ratio", 8.0))
    oswald = float(params.get("oswald_efficiency", 0.8))
    cl_min = float(params.get("cl_min", 0.0))
    cl_max = float(params.get("cl_max", 1.2))
    n = 50
    points = []
    for i in range(n):
        cl = cl_min + (cl_max - cl_min) * i / (n - 1)
        cdi = cl * cl / (math.pi * oswald * aspect_ratio)
        drag = 0.5 * rho * speed * speed * area * cdi
        points.append({"lift_coefficient": cl, "induced_drag_N": drag})
    return points, _series_meta("升力系数 CL", [{"key": "induced_drag_N", "label": "诱导阻力 (N)", "unit": "N"}])


def adapter_mach_number(params: dict):
    """马赫数：a = sqrt(γRT)，M = v/a，扫描飞行高度。"""
    velocity = float(params.get("true_airspeed_m_s", 250.0))
    alt_max = float(params.get("altitude_max_km", 20.0))
    gamma = 1.4
    r_gas = 287.05
    t0 = 288.15
    lapse = 0.0065
    n = 80
    points = []
    for i in range(n):
        h = alt_max * i / (n - 1) * 1000.0
        t = max(t0 - lapse * h, 216.65)
        a = math.sqrt(gamma * r_gas * t)
        points.append({"alt_km": h / 1000.0, "mach": velocity / a})
    return points, _series_meta("高度 (km)", [{"key": "mach", "label": "马赫数 M", "unit": "1"}])


# ---------------------------------------------------------------- 电路补充

def adapter_rl_charge(params: dict):
    """RL 电路电流建立：i(t) = (V/R)(1-e^(-tR/L))。"""
    voltage = float(params.get("voltage_V", 12.0))
    resistance = float(params.get("resistance", 100.0))
    inductance = float(params.get("inductance_H", 0.5))
    duration = float(params.get("duration_s", 0.05))
    n = 100
    points = []
    for i in range(n):
        t = duration * i / (n - 1)
        current = (voltage / resistance) * (1.0 - math.exp(-t * resistance / inductance))
        points.append({"t_s": t, "current_A": current})
    return points, _series_meta("时间 (s)", [{"key": "current_A", "label": "电流 (A)", "unit": "A"}])


def adapter_rlc_oscillation(params: dict):
    """RLC 欠阻尼阶跃响应：v_c(t) = V0[1-e^(-αt)(cos(ωd·t)+α/ωd·sin(ωd·t))]。"""
    voltage = float(params.get("voltage_V", 12.0))
    resistance = float(params.get("resistance", 20.0))
    inductance = float(params.get("inductance_H", 0.1))
    capacitance = float(params.get("capacitance_F", 1e-5))
    duration = float(params.get("duration_s", 0.02))
    alpha = resistance / (2.0 * inductance)
    w0 = 1.0 / math.sqrt(inductance * capacitance)
    n = 200
    points = []
    for i in range(n):
        t = duration * i / (n - 1)
        if alpha < w0:
            wd = math.sqrt(w0 * w0 - alpha * alpha)
            vc = voltage * (1.0 - math.exp(-alpha * t) * (math.cos(wd * t) + alpha / wd * math.sin(wd * t)))
        else:
            vc = voltage * (1.0 - (1.0 + alpha * t) * math.exp(-alpha * t))
        points.append({"t_s": t, "voltage_V": vc})
    return points, _series_meta("时间 (s)", [{"key": "voltage_V", "label": "电容电压 (V)", "unit": "V"}])


def adapter_ac_impedance(params: dict):
    """RC 串联交流阻抗幅值 |Z| = sqrt(R² + (1/ωC)²)，扫描频率。"""
    resistance = float(params.get("resistance", 1000.0))
    capacitance = float(params.get("capacitance_F", 1e-6))
    f_min = float(params.get("freq_min_hz", 10.0))
    f_max = float(params.get("freq_max_hz", 100000.0))
    n = 100
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        freq = f_min * (f_max / f_min) ** ratio
        omega = 2.0 * math.pi * freq
        z = math.sqrt(resistance * resistance + (1.0 / (omega * capacitance)) ** 2)
        points.append({"freq_hz": freq, "impedance_ohm": z})
    return points, _series_meta("频率 (Hz)", [{"key": "impedance_ohm", "label": "阻抗模值 (Ω)", "unit": "Ω"}])


def adapter_lowpass_filter(params: dict):
    """一阶 RC 低通滤波器频响增益：|H| = 1/sqrt(1+(f/fc)²)，dB 表示。"""
    resistance = float(params.get("resistance", 1000.0))
    capacitance = float(params.get("capacitance_F", 1e-6))
    f_min = float(params.get("freq_min_hz", 10.0))
    f_max = float(params.get("freq_max_hz", 100000.0))
    fc = 1.0 / (2.0 * math.pi * resistance * capacitance)
    n = 100
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        freq = f_min * (f_max / f_min) ** ratio
        gain = 1.0 / math.sqrt(1.0 + (freq / fc) ** 2)
        gain_db = 20.0 * math.log10(max(gain, 1e-12))
        points.append({"freq_hz": freq, "gain_dB": gain_db})
    return points, _series_meta("频率 (Hz)", [{"key": "gain_dB", "label": "增益 (dB)", "unit": "dB"}])


# ---------------------------------------------------------------- 第二轮扩充

def adapter_kepler_third_law(params: dict):
    """开普勒第三定律：T = 2π·sqrt(a³/μ)，扫描轨道高度。"""
    alt_min = float(params.get("alt_min_km", 200.0))
    alt_max = float(params.get("alt_max_km", 40000.0))
    mu = 398600.4415
    re = 6378.137
    n = 60
    points = []
    for i in range(n):
        alt = alt_min + (alt_max - alt_min) * i / (n - 1)
        a = re + alt
        period_h = 2.0 * math.pi * math.sqrt(a ** 3 / mu) / 3600.0
        points.append({"alt_km": alt, "period_h": period_h})
    return points, _series_meta("轨道高度 (km)", [{"key": "period_h", "label": "轨道周期 (小时)", "unit": "小时"}])


def adapter_escape_velocity(params: dict):
    """逃逸速度：ve = sqrt(2μ/r)，扫描高度。"""
    alt_min = float(params.get("alt_min_km", 0.0))
    alt_max = float(params.get("alt_max_km", 100000.0))
    mu = 398600.4415
    re = 6378.137
    n = 60
    points = []
    for i in range(n):
        alt = alt_min + (alt_max - alt_min) * i / (n - 1)
        ve = math.sqrt(2.0 * mu / (re + alt))
        points.append({"alt_km": alt, "escape_velocity_kms": ve})
    return points, _series_meta("高度 (km)", [{"key": "escape_velocity_kms", "label": "逃逸速度 (km/s)", "unit": "km/s"}])


def _clausius_clapeyron_qsat(temp_k: float) -> float:
    """Clausius-Clapeyron 饱和比湿（简化），temp_k 开尔文。"""
    es = 611.2 * math.exp(17.67 * (temp_k - 273.15) / (temp_k - 29.65))
    return 0.622 * es / 100000.0


def adapter_hydrological_cycle(params: dict):
    """水循环：蒸发率按 C-C 关系约每升温 1K 增加 7%，扫描全球温升。"""
    warming_max = float(params.get("warming_max_K", 4.0))
    base_evap = float(params.get("base_evaporation", 100.0))
    rate_per_k = float(params.get("evap_rate_per_k", 0.07))
    n = 50
    points = []
    for i in range(n):
        dt = warming_max * i / (n - 1)
        evap = base_evap * (1.0 + rate_per_k) ** dt
        points.append({"warming_K": dt, "evaporation_pct": evap})
    return points, _series_meta("全球温升 (K)", [{"key": "evaporation_pct", "label": "蒸发率（相对值）", "unit": "%"}])


def adapter_ocean_acidification(params: dict):
    """海洋酸化：pCO2 上升 → pH 下降（简化平衡式），扫描大气 CO2。"""
    co2_min = float(params.get("co2_min_ppm", 280.0))
    co2_max = float(params.get("co2_max_ppm", 1200.0))
    ph_ref = float(params.get("ph_reference", 8.15))
    sensitivity = float(params.get("ph_sensitivity", 0.002))
    n = 60
    points = []
    for i in range(n):
        co2 = co2_min + (co2_max - co2_min) * i / (n - 1)
        ph = ph_ref - sensitivity * (co2 - co2_min)
        points.append({"co2_ppm": co2, "ocean_ph": ph})
    return points, _series_meta("大气 CO2 (ppm)", [{"key": "ocean_ph", "label": "海洋表层 pH", "unit": "pH"}])


def adapter_island_biogeography(params: dict):
    """岛屿生物地理学种-面积关系：S = c·A^z，扫描岛屿面积。"""
    area_min = float(params.get("area_min_km2", 1.0))
    area_max = float(params.get("area_max_km2", 100000.0))
    c = float(params.get("constant_c", 10.0))
    z = float(params.get("exponent_z", 0.3))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        area = area_min * (area_max / area_min) ** ratio
        species = c * (area ** z)
        points.append({"area_km2": area, "species_richness": species})
    return points, _series_meta("岛屿面积 (km²)", [{"key": "species_richness", "label": "物种数 S", "unit": "种"}])


def adapter_metapopulation(params: dict):
    """集合种群（Levins 模型）：dp/dt = cp(1-p) - ep，欧拉积分。"""
    c = float(params.get("colonization_rate", 0.4))
    e = float(params.get("extinction_rate", 0.15))
    p0 = float(params.get("initial_occupancy", 0.05))
    months = float(params.get("months", 60.0))
    dt = 0.05
    p = p0
    n = int(months / dt)
    points = []
    for i in range(n):
        if i % 4 == 0:
            points.append({"t_month": round(i * dt, 2), "occupancy": p})
        p += (c * p * (1.0 - p) - e * p) * dt
    return points, _series_meta("时间 (月)", [{"key": "occupancy", "label": "斑块占据率 p", "unit": "1"}])


def adapter_stokes_settling(params: dict):
    """斯托克斯沉降：v = (ρp-ρf)g·d²/(18μ)，扫描颗粒粒径。"""
    d_min = float(params.get("diameter_min_mm", 0.001))
    d_max = float(params.get("diameter_max_mm", 1.0))
    particle_density = float(params.get("particle_density", 2650.0))
    fluid_density = float(params.get("fluid_density", 998.0))
    viscosity = float(params.get("viscosity", 0.001))
    g = 9.80665
    n = 60
    points = []
    for i in range(n):
        d_mm = d_min + (d_max - d_min) * i / (n - 1)
        d_m = d_mm / 1000.0
        v = (particle_density - fluid_density) * g * d_m * d_m / (18.0 * viscosity)
        points.append({"diameter_mm": d_mm, "settling_velocity_m_s": v})
    return points, _series_meta("颗粒粒径 (mm)", [{"key": "settling_velocity_m_s", "label": "沉降速度 (m/s)", "unit": "m/s"}])


def adapter_open_channel_flow(params: dict):
    """明渠流量（曼宁公式）：Q = (1/n)·A·R^(2/3)·S^0.5，扫描水深。"""
    width = float(params.get("channel_width_m", 5.0))
    slope = float(params.get("channel_slope", 0.001))
    manning_n = float(params.get("manning_n", 0.03))
    depth_max = float(params.get("depth_max_m", 3.0))
    n = 60
    points = []
    for i in range(n):
        depth = 0.05 + (depth_max - 0.05) * i / (n - 1)
        area = width * depth
        perimeter = width + 2.0 * depth
        radius = area / perimeter
        q = (1.0 / manning_n) * area * (radius ** (2.0 / 3.0)) * math.sqrt(slope)
        points.append({"depth_m": depth, "discharge_m3_s": q})
    return points, _series_meta("水深 (m)", [{"key": "discharge_m3_s", "label": "流量 (m³/s)", "unit": "m³/s"}])


def adapter_glide_ratio(params: dict):
    """滑翔比 = 升阻比 L/D，扫描升力系数。"""
    cd0 = float(params.get("zero_lift_cd", 0.02))
    aspect_ratio = float(params.get("aspect_ratio", 8.0))
    oswald = float(params.get("oswald_efficiency", 0.8))
    cl_min = float(params.get("cl_min", 0.1))
    cl_max = float(params.get("cl_max", 1.5))
    n = 50
    points = []
    for i in range(n):
        cl = cl_min + (cl_max - cl_min) * i / (n - 1)
        cd = cd0 + cl * cl / (math.pi * oswald * aspect_ratio)
        points.append({"lift_coefficient": cl, "glide_ratio": cl / cd})
    return points, _series_meta("升力系数 CL", [{"key": "glide_ratio", "label": "滑翔比 L/D", "unit": "1"}])


def adapter_wind_turbine_power(params: dict):
    """风力机功率：P = 0.5ρ·A·v³·Cp（Cp 上限为贝茨极限 16/27），扫描风速。"""
    radius = float(params.get("rotor_radius_m", 30.0))
    rho = float(params.get("air_density", 1.225))
    cp = float(params.get("power_coefficient", 0.45))
    v_min = float(params.get("wind_min_m_s", 3.0))
    v_max = float(params.get("wind_max_m_s", 25.0))
    n = 50
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        power = 0.5 * rho * math.pi * radius * radius * (v ** 3) * cp
        points.append({"wind_speed_m_s": v, "power_kw": power / 1000.0})
    return points, _series_meta("风速 (m/s)", [{"key": "power_kw", "label": "输出功率 (kW)", "unit": "kW"}])


def adapter_voltage_divider(params: dict):
    """电阻分压器：Vout = Vin·R2/(R1+R2)，扫描 R2。"""
    vin = float(params.get("input_voltage_V", 12.0))
    r1 = float(params.get("r1_ohm", 1000.0))
    r2_min = float(params.get("r2_min_ohm", 100.0))
    r2_max = float(params.get("r2_max_ohm", 10000.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        r2 = r2_min * (r2_max / r2_min) ** ratio
        vout = vin * r2 / (r1 + r2)
        points.append({"r2_ohm": r2, "output_voltage_V": vout})
    return points, _series_meta("电阻 R2 (Ω)", [{"key": "output_voltage_V", "label": "输出电压 (V)", "unit": "V"}])


def adapter_diode_iv(params: dict):
    """二极管伏安特性（Shockley 方程）：I = Is·(e^(V/nVt) - 1)，扫描电压。"""
    is_s = float(params.get("saturation_current_A", 1e-12))
    n_factor = float(params.get("ideality_factor", 1.5))
    temp_c = float(params.get("temperature_C", 25.0))
    v_min = float(params.get("voltage_min_V", -0.5))
    v_max = float(params.get("voltage_max_V", 1.2))
    vt = 1.380649e-23 * (temp_c + 273.15) / 1.602176634e-19
    n = 80
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        current = is_s * (math.exp(v / (n_factor * vt)) - 1.0)
        points.append({"voltage_V": v, "current_A": current})
    return points, _series_meta("电压 (V)", [{"key": "current_A", "label": "电流 (A)", "unit": "A"}])


# ---------------------------------------------------------------- 第三轮扩充

def adapter_sun_sync_inclination(params: dict):
    """太阳同步轨道倾角：cos(i) ≈ -((Re+h)/12352)^(7/2)，扫描高度。"""
    alt_min = float(params.get("alt_min_km", 300.0))
    alt_max = float(params.get("alt_max_km", 2000.0))
    re = 6378.137
    n = 60
    points = []
    for i in range(n):
        h = alt_min + (alt_max - alt_min) * i / (n - 1)
        ratio = (re + h) / 12352.0
        inc = math.degrees(math.acos(max(-1.0, min(1.0, -(ratio ** 3.5)))))
        points.append({"alt_km": h, "inclination_deg": inc})
    return points, _series_meta("轨道高度 (km)", [{"key": "inclination_deg", "label": "太阳同步倾角 (度)", "unit": "度"}])


def adapter_coverage_swath(params: dict):
    """卫星对地覆盖：地面覆盖直径 = 2·Re·acos(Re/(Re+h))，扫描高度。"""
    alt_min = float(params.get("alt_min_km", 200.0))
    alt_max = float(params.get("alt_max_km", 40000.0))
    re = 6378.137
    n = 60
    points = []
    for i in range(n):
        h = alt_min + (alt_max - alt_min) * i / (n - 1)
        lam = math.acos(re / (re + h))
        diameter = 2.0 * re * lam
        points.append({"alt_km": h, "coverage_diameter_km": diameter})
    return points, _series_meta("轨道高度 (km)", [{"key": "coverage_diameter_km", "label": "对地覆盖直径 (km)", "unit": "公里"}])


def adapter_deorbit_time(params: dict):
    """轨道衰减时间估算：t = Δh/(ρ·v·Cd·Am·H)，扫描高度下降量。"""
    altitude = float(params.get("altitude_km", 450.0))
    area_to_mass = float(params.get("area_to_mass", 0.02))
    cd = float(params.get("drag_coefficient", 2.2))
    rho0 = 1.225
    h_scale = 8.5
    mu = 398600.4415
    re = 6378.137
    rho = rho0 * math.exp(-altitude / h_scale)
    v = math.sqrt(mu / (re + altitude)) * 1000.0
    decay_rate = rho * v * cd * area_to_mass * h_scale * 1000.0
    dh_max = float(params.get("altitude_drop_km", 200.0))
    n = 50
    points = []
    for i in range(n):
        dh = 0.1 + (dh_max - 0.1) * i / (n - 1)
        t_days = dh * 1000.0 / decay_rate / 86400.0
        points.append({"altitude_drop_km": dh, "decay_time_days": t_days})
    return points, _series_meta("高度下降量 (km)", [{"key": "decay_time_days", "label": "衰减时间 (天)", "unit": "天"}])


def adapter_carbon_cycle_box(params: dict):
    """三箱碳循环（大气-表层海洋-深海），欧拉积分，扫描年份。"""
    emissions = float(params.get("emissions_gtc_yr", 10.0))
    k_as = float(params.get("air_to_surface", 0.12))
    k_sa = float(params.get("surface_to_air", 0.10))
    k_sd = float(params.get("surface_to_deep", 0.05))
    k_ds = float(params.get("deep_to_surface", 0.02))
    years = float(params.get("years", 100.0))
    dt = 0.05
    a = 830.0
    s = 725.0
    d = 38000.0
    n = int(years / dt)
    points = []
    for i in range(n):
        if i % 10 == 0:
            points.append({"t_year": round(i * dt, 2), "atmosphere_GtC": a, "surface_ocean_GtC": s, "deep_ocean_GtC": d / 10.0})
        a += (emissions - k_as * a + k_sa * s) * dt
        s += (k_as * a - k_sa * s - k_sd * s + k_ds * d) * dt
        d += (k_sd * s - k_ds * d) * dt
    return points, _series_meta("时间 (年)", [
        {"key": "atmosphere_GtC", "label": "大气碳 (GtC)", "unit": "GtC"},
        {"key": "surface_ocean_GtC", "label": "表层海洋碳 (GtC)", "unit": "GtC"},
        {"key": "deep_ocean_GtC", "label": "深海碳 (×10 GtC)", "unit": "GtC"},
    ])


def adapter_ice_albedo_feedback(params: dict):
    """冰反照率反馈：冰盖比例随温度变化，扫描太阳常数。"""
    s_min = float(params.get("solar_min", 1100.0))
    s_max = float(params.get("solar_max", 1500.0))
    ice_albedo = float(params.get("ice_albedo", 0.6))
    water_albedo = float(params.get("water_albedo", 0.1))
    t_mid = float(params.get("transition_temp_K", 273.0))
    t_width = float(params.get("transition_width_K", 8.0))
    greenhouse = float(params.get("greenhouse_forcing", 150.0))
    sigma = 5.670374419e-8
    n = 60
    points = []
    for i in range(n):
        solar = s_min + (s_max - s_min) * i / (n - 1)
        t_guess = 280.0
        for _k in range(12):
            f_ice = 1.0 / (1.0 + math.exp((t_guess - t_mid) / t_width))
            albedo = f_ice * ice_albedo + (1.0 - f_ice) * water_albedo
            t_new = ((solar * (1.0 - albedo) / 4.0 + greenhouse) / sigma) ** 0.25
            t_guess = 0.7 * t_guess + 0.3 * t_new
        points.append({"solar_W_m2": solar, "temperature_K": t_guess})
    return points, _series_meta("太阳常数 (W/m²)", [{"key": "temperature_K", "label": "全球温度 (K)", "unit": "K"}])


def adapter_urban_heat_island(params: dict):
    """城市热岛强度：ΔT ≈ k·log10(人口)，扫描城市人口。"""
    p_min = float(params.get("population_min", 1000.0))
    p_max = float(params.get("population_max", 10000000.0))
    k = float(params.get("intensity_coefficient", 1.5))
    n = 50
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        pop = p_min * (p_max / p_min) ** ratio
        dt = k * math.log10(pop / 1000.0)
        points.append({"population": pop, "heat_island_K": dt})
    return points, _series_meta("城市人口 (人)", [{"key": "heat_island_K", "label": "热岛强度 (K)", "unit": "K"}])


def adapter_allee_effect(params: dict):
    """阿利效应：dN/dt = rN(1-N/K)(N/A - 1)，欧拉积分。"""
    r = float(params.get("growth_rate", 0.2))
    k = float(params.get("carrying_capacity", 100.0))
    a_thr = float(params.get("allee_threshold", 20.0))
    n0 = float(params.get("initial_population", 15.0))
    months = float(params.get("months", 100.0))
    dt = 0.05
    n = n0
    n_steps = int(months / dt)
    points = []
    for i in range(n_steps):
        if i % 4 == 0:
            points.append({"t_month": round(i * dt, 2), "population": n})
        n += r * n * (1.0 - n / k) * (n / a_thr - 1.0) * dt
    return points, _series_meta("时间 (月)", [{"key": "population", "label": "种群数量 (只)", "unit": "只"}])


def adapter_food_chain_3(params: dict):
    """三营养级食物链（植物-食草者-捕食者），欧拉积分。"""
    r = float(params.get("plant_growth", 0.5))
    k = float(params.get("plant_capacity", 200.0))
    a = float(params.get("herbivore_predation", 0.02))
    b = float(params.get("carnivore_predation", 0.03))
    e1 = float(params.get("herbivore_efficiency", 0.15))
    e2 = float(params.get("carnivore_efficiency", 0.1))
    m1 = float(params.get("herbivore_death", 0.08))
    m2 = float(params.get("carnivore_death", 0.06))
    months = float(params.get("months", 200.0))
    dt = 0.05
    p = 100.0
    h = 20.0
    c = 5.0
    n_steps = int(months / dt)
    points = []
    for i in range(n_steps):
        if i % 4 == 0:
            points.append({"t_month": round(i * dt, 2), "plants": p, "herbivores": h, "carnivores": c})
        p += (r * p * (1.0 - p / k) - a * p * h) * dt
        h += (e1 * a * p * h - b * h * c - m1 * h) * dt
        c += (e2 * b * h * c - m2 * c) * dt
        p = max(0.0, min(p, 1e12))
        h = max(0.0, min(h, 1e12))
        c = max(0.0, min(c, 1e12))
    return points, _series_meta("时间 (月)", [
        {"key": "plants", "label": "植物 (株)", "unit": "株"},
        {"key": "herbivores", "label": "食草动物 (只)", "unit": "只"},
        {"key": "carnivores", "label": "捕食者 (只)", "unit": "只"},
    ])


def adapter_shannon_index(params: dict):
    """香农多样性指数 H = -Σp·ln(p)，扫描物种数（丰度按幂律递减）。"""
    species_min = int(params.get("species_min", 2))
    species_max = int(params.get("species_max", 50))
    exponent = float(params.get("abundance_exponent", 1.0))
    points = []
    for n in range(species_min, species_max + 1):
        weights = [1.0 / (float(i) ** exponent) for i in range(1, n + 1)]
        total = sum(weights)
        h = 0.0
        for w in weights:
            p = w / total
            h -= p * math.log(p)
        points.append({"species_count": n, "shannon_index": h})
    return points, _series_meta("物种数", [{"key": "shannon_index", "label": "香农多样性指数 H", "unit": "1"}])


def adapter_couette_flow(params: dict):
    """库埃特流速度剖面 u(y) = U·y/h，扫描板间位置。"""
    plate_speed = float(params.get("plate_speed_m_s", 1.0))
    gap = float(params.get("gap_height_m", 0.01))
    n = 40
    points = []
    for i in range(n):
        y = gap * i / (n - 1)
        points.append({"y_m": y, "velocity_m_s": plate_speed * y / gap})
    return points, _series_meta("距静止板位置 (m)", [{"key": "velocity_m_s", "label": "流速 (m/s)", "unit": "m/s"}])


def adapter_hydraulic_jump(params: dict):
    """水跃共轭水深比 y2/y1 = (√(1+8Fr1²)-1)/2，扫描上游弗劳德数。"""
    fr_min = float(params.get("froude_min", 1.2))
    fr_max = float(params.get("froude_max", 10.0))
    n = 50
    points = []
    for i in range(n):
        fr = fr_min + (fr_max - fr_min) * i / (n - 1)
        ratio = (math.sqrt(1.0 + 8.0 * fr * fr) - 1.0) / 2.0
        points.append({"froude_number": fr, "depth_ratio": ratio})
    return points, _series_meta("上游弗劳德数 Fr1", [{"key": "depth_ratio", "label": "共轭水深比 y2/y1", "unit": "1"}])


def adapter_porous_media(params: dict):
    """达西渗流定律：Q = k·A·Δh/(μ·L)，扫描渗透率。"""
    k_min = float(params.get("permeability_min_m2", 1e-12))
    k_max = float(params.get("permeability_max_m2", 1e-9))
    area = float(params.get("cross_area_m2", 1.0))
    head_diff = float(params.get("head_difference_m", 10.0))
    length = float(params.get("flow_length_m", 100.0))
    viscosity = float(params.get("viscosity", 0.001))
    g = 9.80665
    rho = 1000.0
    n = 50
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        k = k_min * (k_max / k_min) ** ratio
        q = k * area * rho * g * head_diff / (viscosity * length)
        points.append({"permeability_m2": k, "flow_rate_m3_s": q})
    return points, _series_meta("渗透率 (m²)", [{"key": "flow_rate_m3_s", "label": "渗流量 (m³/s)", "unit": "m³/s"}])


def adapter_stall_speed(params: dict):
    """失速速度 vs = √(2·W/(ρ·S·CLmax))，扫描翼载。"""
    wing_load_min = float(params.get("wing_loading_min", 50.0))
    wing_load_max = float(params.get("wing_loading_max", 500.0))
    rho = float(params.get("air_density", 1.225))
    cl_max = float(params.get("max_lift_coefficient", 1.6))
    n = 50
    points = []
    for i in range(n):
        wl = wing_load_min + (wing_load_max - wing_load_min) * i / (n - 1)
        vs = math.sqrt(2.0 * wl / (rho * cl_max))
        points.append({"wing_loading": wl, "stall_speed_m_s": vs})
    return points, _series_meta("翼载 W/S (N/m²)", [{"key": "stall_speed_m_s", "label": "失速速度 (m/s)", "unit": "m/s"}])


def adapter_propeller_thrust(params: dict):
    """螺旋桨推力（动量理论近似）：T ≈ η·P/v，扫描前进速度。"""
    power_w = float(params.get("shaft_power_w", 100000.0))
    efficiency = float(params.get("propeller_efficiency", 0.8))
    v_min = float(params.get("airspeed_min_m_s", 10.0))
    v_max = float(params.get("airspeed_max_m_s", 100.0))
    n = 50
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        thrust = efficiency * power_w / v
        points.append({"airspeed_m_s": v, "thrust_N": thrust})
    return points, _series_meta("前进速度 (m/s)", [{"key": "thrust_N", "label": "推力 (N)", "unit": "N"}])


def adapter_parachute_descent(params: dict):
    """降落伞终端速度 vt = √(2mg/(ρ·Cd·A))，扫描载荷质量。"""
    m_min = float(params.get("mass_min_kg", 10.0))
    m_max = float(params.get("mass_max_kg", 200.0))
    canopy_area = float(params.get("canopy_area_m2", 50.0))
    rho = float(params.get("air_density", 1.225))
    cd = float(params.get("drag_coefficient", 1.4))
    g = 9.80665
    n = 50
    points = []
    for i in range(n):
        m = m_min + (m_max - m_min) * i / (n - 1)
        vt = math.sqrt(2.0 * m * g / (rho * cd * canopy_area))
        points.append({"mass_kg": m, "terminal_velocity_m_s": vt})
    return points, _series_meta("载荷质量 (kg)", [{"key": "terminal_velocity_m_s", "label": "终端下降速度 (m/s)", "unit": "m/s"}])


def adapter_pitot_static(params: dict):
    """皮托管空速：v = √(2Δp/ρ)，扫描动压。"""
    dp_max = float(params.get("pressure_max_pa", 5000.0))
    rho = float(params.get("air_density", 1.225))
    n = 50
    points = []
    for i in range(n):
        dp = dp_max * i / (n - 1)
        v = math.sqrt(2.0 * dp / rho)
        points.append({"dynamic_pressure_pa": dp, "airspeed_m_s": v})
    return points, _series_meta("动压 (Pa)", [{"key": "airspeed_m_s", "label": "空速 (m/s)", "unit": "m/s"}])


def adapter_wheatstone_bridge(params: dict):
    """惠斯通电桥输出：Vout = Vin·(R3/(R2+R3) - Rx/(R1+Rx))，扫描 Rx。"""
    vin = float(params.get("input_voltage_V", 5.0))
    r1 = float(params.get("r1_ohm", 1000.0))
    r2 = float(params.get("r2_ohm", 1000.0))
    r3 = float(params.get("r3_ohm", 1000.0))
    rx_min = float(params.get("rx_min_ohm", 500.0))
    rx_max = float(params.get("rx_max_ohm", 1500.0))
    n = 60
    points = []
    for i in range(n):
        rx = rx_min + (rx_max - rx_min) * i / (n - 1)
        vout = vin * (r3 / (r2 + r3) - rx / (r1 + rx))
        points.append({"rx_ohm": rx, "bridge_output_V": vout})
    return points, _series_meta("待测电阻 Rx (Ω)", [{"key": "bridge_output_V", "label": "电桥输出 (V)", "unit": "V"}])


def adapter_opamp_gain(params: dict):
    """反相运放增益：G = -Rf/Rin，扫描反馈电阻。"""
    r_in = float(params.get("input_resistance_ohm", 1000.0))
    rf_min = float(params.get("feedback_r_min_ohm", 1000.0))
    rf_max = float(params.get("feedback_r_max_ohm", 100000.0))
    n = 50
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        rf = rf_min * (rf_max / rf_min) ** ratio
        points.append({"feedback_ohm": rf, "gain": -rf / r_in})
    return points, _series_meta("反馈电阻 Rf (Ω)", [{"key": "gain", "label": "电压增益 G", "unit": "倍"}])


def adapter_transformer(params: dict):
    """理想变压器：V2 = V1·N2/N1，扫描匝数比。"""
    v1 = float(params.get("primary_voltage_V", 220.0))
    ratio_min = float(params.get("turns_ratio_min", 0.1))
    ratio_max = float(params.get("turns_ratio_max", 5.0))
    n = 50
    points = []
    for i in range(n):
        ratio = ratio_min + (ratio_max - ratio_min) * i / (n - 1)
        points.append({"turns_ratio": ratio, "secondary_voltage_V": v1 * ratio})
    return points, _series_meta("匝数比 N2/N1", [{"key": "secondary_voltage_V", "label": "次级电压 (V)", "unit": "V"}])


def adapter_species_competition(params: dict):
    """N 物种竞争模型（Lotka-Volterra 竞争型推广），物种数由用户设定。"""
    n_species = int(params.get("species_count", 4))
    n_species = max(2, min(n_species, 6))
    r = float(params.get("growth_rate", 0.5))
    k = float(params.get("carrying_capacity", 100.0))
    a = float(params.get("competition_coefficient", 0.5))
    n0 = float(params.get("initial_population", 10.0))
    months = float(params.get("months", 80.0))
    dt = 0.05
    n_steps = int(months / dt)
    # 各物种参数做确定性扰动，避免全对称退化
    r_list = [r * (0.8 + 0.4 * math.modf(math.sin((i + 1) * 12.9898) * 43758.5453)[0]) for i in range(n_species)]
    k_list = [k * (0.8 + 0.4 * math.modf(math.sin((i + 2) * 78.233) * 24634.6345)[0]) for i in range(n_species)]
    pops = [n0 * (1.0 + 0.1 * float(i)) for i in range(n_species)]
    points = []
    for step in range(n_steps):
        if step % 4 == 0:
            row = {"t_month": round(step * dt, 2)}
            for i in range(n_species):
                row["species_%d" % (i + 1)] = pops[i]
            points.append(row)
        new_pops = []
        for i in range(n_species):
            comp = 0.0
            for j in range(n_species):
                if j != i:
                    comp += a * pops[j]
            growth = r_list[i] * pops[i] * (1.0 - (pops[i] + comp) / k_list[i])
            new_pops.append(pops[i] + growth * dt)
        pops = [max(0.0, min(x, 1e12)) for x in new_pops]
    series = [{"key": "species_%d" % (i + 1), "label": "物种 %d (只)" % (i + 1), "unit": "只"} for i in range(n_species)]
    return points, _series_meta("时间 (月)", series)


# ---------------------------------------------------------------- 第四轮扩充：热力学

def adapter_ideal_gas_law(params: dict):
    """理想气体状态方程：PV=nRT，扫描体积。"""
    n_mol = float(params.get("moles_mol", 1.0))
    temp_k = float(params.get("temperature_K", 300.0))
    v_min = float(params.get("volume_min_L", 1.0))
    v_max = float(params.get("volume_max_L", 100.0))
    r = 8.31446261815324
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        v_l = v_min * (v_max / v_min) ** ratio
        p = n_mol * r * temp_k / (v_l / 1000.0)
        points.append({"volume_L": v_l, "pressure_Pa": p})
    return points, _series_meta("体积 (L)", [{"key": "pressure_Pa", "label": "压强 (Pa)", "unit": "Pa"}])


def adapter_carnot_efficiency(params: dict):
    """卡诺循环效率上限：η=1-Tc/Th，扫描冷源温度。"""
    hot_k = float(params.get("hot_temp_K", 600.0))
    cold_min = float(params.get("cold_min_K", 273.0))
    cold_max = float(params.get("cold_max_K", 550.0))
    n = 50
    points = []
    for i in range(n):
        tc = cold_min + (cold_max - cold_min) * i / (n - 1)
        eta = max(0.0, 1.0 - tc / hot_k)
        points.append({"cold_temp_K": tc, "efficiency": eta})
    return points, _series_meta("冷源温度 (K)", [{"key": "efficiency", "label": "卡诺效率 η", "unit": "1"}])


def adapter_otto_cycle(params: dict):
    """奥托循环（汽油机）效率：η=1-1/r^(γ-1)，扫描压缩比。"""
    r_min = float(params.get("ratio_min", 4.0))
    r_max = float(params.get("ratio_max", 15.0))
    gamma = float(params.get("gamma_ratio", 1.4))
    n = 50
    points = []
    for i in range(n):
        r = r_min + (r_max - r_min) * i / (n - 1)
        eta = 1.0 - 1.0 / (r ** (gamma - 1.0))
        points.append({"compression_ratio": r, "efficiency": eta})
    return points, _series_meta("压缩比 r", [{"key": "efficiency", "label": "循环效率 η", "unit": "1"}])


def adapter_rankine_efficiency(params: dict):
    """朗肯循环（蒸汽轮机）效率：η≈q·(1-Tc/Th)，扫描锅炉温度。"""
    condenser_k = float(params.get("condenser_temp_K", 310.0))
    boiler_min = float(params.get("boiler_min_K", 400.0))
    boiler_max = float(params.get("boiler_max_K", 900.0))
    quality = float(params.get("quality_factor", 0.85))
    n = 50
    points = []
    for i in range(n):
        th = boiler_min + (boiler_max - boiler_min) * i / (n - 1)
        eta = max(0.0, quality * (1.0 - condenser_k / th))
        points.append({"boiler_temp_K": th, "efficiency": eta})
    return points, _series_meta("锅炉温度 (K)", [{"key": "efficiency", "label": "循环效率 η", "unit": "1"}])


def adapter_heat_conduction(params: dict):
    """傅里叶导热定律：Q=kAΔT/L，扫描温差。"""
    k = float(params.get("conductivity", 50.0))
    area = float(params.get("area_m2", 0.01))
    length = float(params.get("length_m", 0.1))
    dt_max = float(params.get("temp_diff_max_K", 500.0))
    n = 50
    points = []
    for i in range(n):
        dt = dt_max * i / (n - 1)
        q = k * area * dt / length
        points.append({"temp_diff_K": dt, "heat_flow_W": q})
    return points, _series_meta("温差 (K)", [{"key": "heat_flow_W", "label": "热流量 (W)", "unit": "W"}])


def adapter_newton_cooling(params: dict):
    """牛顿冷却定律：T(t)=Ta+(T0-Ta)e^(-kt)，时间演化。"""
    ambient = float(params.get("ambient_temp_C", 25.0))
    initial = float(params.get("initial_temp_C", 100.0))
    k = float(params.get("cooling_coefficient", 0.05))
    minutes = float(params.get("minutes", 60.0))
    dt = 0.5
    n_steps = int(minutes / dt)
    points = []
    for i in range(n_steps + 1):
        t = i * dt
        temp = ambient + (initial - ambient) * math.exp(-k * t)
        points.append({"t_min": t, "temperature_C": temp})
    return points, _series_meta("时间 (分钟)", [{"key": "temperature_C", "label": "温度 (°C)", "unit": "°C"}])


def adapter_stefan_boltzmann(params: dict):
    """斯特藩-玻尔兹曼辐射：P=εσAT⁴，扫描温度。"""
    emissivity = float(params.get("emissivity", 0.9))
    area = float(params.get("area_m2", 0.01))
    t_min = float(params.get("temp_min_K", 300.0))
    t_max = float(params.get("temp_max_K", 1500.0))
    sigma = 5.670374419e-8
    n = 60
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        p = emissivity * sigma * area * (t ** 4)
        points.append({"temp_K": t, "radiated_power_W": p})
    return points, _series_meta("温度 (K)", [{"key": "radiated_power_W", "label": "辐射功率 (W)", "unit": "W"}])


def adapter_entropy_change(params: dict):
    """熵变：ΔS=mc·ln(T2/T1)，扫描终温。"""
    mass = float(params.get("mass_kg", 1.0))
    specific_heat = float(params.get("specific_heat", 4186.0))
    t1 = float(params.get("initial_temp_K", 300.0))
    t2_max = float(params.get("final_temp_max_K", 600.0))
    n = 50
    points = []
    for i in range(n):
        t2 = t1 + (t2_max - t1) * i / (n - 1)
        ds = mass * specific_heat * math.log(t2 / t1)
        points.append({"final_temp_K": t2, "entropy_change": ds})
    return points, _series_meta("终温 (K)", [{"key": "entropy_change", "label": "熵变 ΔS (J/K)", "unit": "J/K"}])


def adapter_clausius_clapeyron(params: dict):
    """克劳修斯-克拉佩龙饱和蒸气压：es(T)，扫描温度。"""
    t_min = float(params.get("temp_min_C", -20.0))
    t_max = float(params.get("temp_max_C", 60.0))
    n = 80
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        es = 611.2 * math.exp(17.67 * t / (t + 243.5))
        points.append({"temp_C": t, "vapor_pressure_Pa": es})
    return points, _series_meta("温度 (°C)", [{"key": "vapor_pressure_Pa", "label": "饱和蒸气压 (Pa)", "unit": "Pa"}])


def adapter_adiabatic_process(params: dict):
    """绝热过程：P2=P1·(V1/V2)^γ，扫描末态体积。"""
    p1 = float(params.get("initial_pressure_Pa", 100000.0))
    v1 = float(params.get("initial_volume_L", 2.0))
    v2_min = float(params.get("final_volume_min_L", 0.5))
    v2_max = float(params.get("final_volume_max_L", 10.0))
    gamma = float(params.get("gamma_ratio", 1.4))
    n = 60
    points = []
    for i in range(n):
        v2 = v2_min + (v2_max - v2_min) * i / (n - 1)
        p2 = p1 * (v1 / v2) ** gamma
        points.append({"final_volume_L": v2, "final_pressure_Pa": p2})
    return points, _series_meta("末态体积 (L)", [{"key": "final_pressure_Pa", "label": "末态压强 (Pa)", "unit": "Pa"}])


def adapter_van_der_waals(params: dict):
    """范德瓦尔斯方程：P=nRT/(V-nb)-a(n/V)²，等温线扫描体积。"""
    n_mol = float(params.get("moles_mol", 1.0))
    temp_k = float(params.get("temperature_K", 300.0))
    a = float(params.get("attraction_a", 0.364))
    b = float(params.get("volume_b", 4.27e-5))
    v_min = float(params.get("volume_min_m3", 0.0001))
    v_max = float(params.get("volume_max_m3", 0.01))
    r = 8.31446261815324
    n = 80
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        p = n_mol * r * temp_k / (v - n_mol * b) - a * (n_mol / v) ** 2
        points.append({"volume_m3": v, "pressure_Pa": p})
    return points, _series_meta("体积 (m³)", [{"key": "pressure_Pa", "label": "压强 (Pa)", "unit": "Pa"}])


def adapter_thermal_expansion(params: dict):
    """线性热膨胀：ΔL=α·L0·ΔT，扫描温差。"""
    alpha = float(params.get("expansion_coefficient", 1.2e-5))
    length0 = float(params.get("initial_length_m", 1.0))
    dt_max = float(params.get("temp_diff_max_K", 200.0))
    n = 50
    points = []
    for i in range(n):
        dt = dt_max * i / (n - 1)
        dl = alpha * length0 * dt
        points.append({"temp_diff_K": dt, "expansion_m": dl})
    return points, _series_meta("温差 (K)", [{"key": "expansion_m", "label": "伸长量 (m)", "unit": "m"}])


def adapter_heat_exchanger_ntu(params: dict):
    """换热器效能-传热单元数法：ε=1-exp(-NTU)，扫描 NTU。"""
    ntu_max = float(params.get("ntu_max", 5.0))
    n = 50
    points = []
    for i in range(n):
        ntu = ntu_max * i / (n - 1)
        eps = 1.0 - math.exp(-ntu)
        points.append({"ntu": ntu, "effectiveness": eps})
    return points, _series_meta("传热单元数 NTU", [{"key": "effectiveness", "label": "换热器效能 ε", "unit": "1"}])


def adapter_exergy_efficiency(params: dict):
    """传热过程㶲损失：Ex=Q·T0·(1/Tc-1/Th)，扫描热源温度。"""
    q = float(params.get("heat_flow_W", 1000.0))
    env_k = float(params.get("environment_temp_K", 300.0))
    cold_k = float(params.get("cold_temp_K", 350.0))
    th_min = float(params.get("hot_min_K", 400.0))
    th_max = float(params.get("hot_max_K", 1500.0))
    n = 50
    points = []
    for i in range(n):
        th = th_min + (th_max - th_min) * i / (n - 1)
        ex = q * env_k * (1.0 / cold_k - 1.0 / th)
        points.append({"hot_temp_K": th, "exergy_destroyed_W": ex})
    return points, _series_meta("热源温度 (K)", [{"key": "exergy_destroyed_W", "label": "㶲损失 (W)", "unit": "W"}])


def adapter_thermal_resistance(params: dict):
    """复合平壁热阻：ΔT=Q·Σ(L/kA)，扫描保温层厚度。"""
    q = float(params.get("heat_flow_W", 100.0))
    area = float(params.get("area_m2", 1.0))
    k_insulation = float(params.get("insulation_conductivity", 0.04))
    base_resistance = float(params.get("base_resistance", 0.1))
    thickness_max = float(params.get("thickness_max_m", 0.3))
    n = 50
    points = []
    for i in range(n):
        thick = thickness_max * i / (n - 1)
        resistance = base_resistance + thick / (k_insulation * area)
        dt = q * resistance
        points.append({"thickness_m": thick, "temp_drop_K": dt})
    return points, _series_meta("保温层厚度 (m)", [{"key": "temp_drop_K", "label": "总温降 (K)", "unit": "K"}])


# ---------------------------------------------------------------- 第五轮扩充：概率论与统计

def _comb(n: int, k: int) -> int:
    return math.comb(n, k)


def adapter_binomial_distribution(params: dict):
    """二项分布概率质量函数：P(X=k)=C(n,k)p^k(1-p)^(n-k)，扫描 k。"""
    n_trials = int(params.get("trials", 20))
    p = float(params.get("probability", 0.5))
    points = []
    for k in range(n_trials + 1):
        prob = _comb(n_trials, k) * (p ** k) * ((1.0 - p) ** (n_trials - k))
        points.append({"k": k, "probability": prob})
    return points, _series_meta("成功次数 k", [{"key": "probability", "label": "概率 P(X=k)", "unit": "1"}])


def adapter_poisson_distribution(params: dict):
    """泊松分布：P(X=k)=λ^k·e^(-λ)/k!，扫描 k。"""
    lam = float(params.get("lambda_rate", 3.0))
    k_max = int(params.get("k_max", 15))
    points = []
    for k in range(k_max + 1):
        prob = (lam ** k) * math.exp(-lam) / math.factorial(k)
        points.append({"k": k, "probability": prob})
    return points, _series_meta("事件次数 k", [{"key": "probability", "label": "概率 P(X=k)", "unit": "1"}])


def adapter_normal_distribution(params: dict):
    """正态分布概率密度：φ(x)=1/(σ√2π)·e^(-(x-μ)²/2σ²)，扫描 x。"""
    mu = float(params.get("mean", 0.0))
    sigma = float(params.get("std_dev", 1.0))
    x_min = float(params.get("x_min", -4.0))
    x_max = float(params.get("x_max", 4.0))
    n = 100
    points = []
    for i in range(n):
        x = x_min + (x_max - x_min) * i / (n - 1)
        pdf = math.exp(-((x - mu) ** 2) / (2.0 * sigma * sigma)) / (sigma * math.sqrt(2.0 * math.pi))
        points.append({"x": x, "density": pdf})
    return points, _series_meta("x", [{"key": "density", "label": "概率密度 φ(x)", "unit": "1"}])


def adapter_exponential_distribution(params: dict):
    """指数分布概率密度：f(x)=λe^(-λx)，扫描 x。"""
    lam = float(params.get("lambda_rate", 1.0))
    x_max = float(params.get("x_max", 5.0))
    n = 60
    points = []
    for i in range(n):
        x = x_max * i / (n - 1)
        pdf = lam * math.exp(-lam * x)
        points.append({"x": x, "density": pdf})
    return points, _series_meta("x", [{"key": "density", "label": "概率密度 f(x)", "unit": "1"}])


def adapter_central_limit_theorem(params: dict):
    """中心极限定理：样本均值标准差随样本量衰减（σ/√n），扫描样本量。"""
    n_min = int(params.get("n_min", 2))
    n_max = int(params.get("n_max", 200))
    sigma_pop = 1.0 / math.sqrt(12.0)
    points = []
    rng = random.Random(42)
    for n in range(n_min, n_max + 1):
        means = []
        for _m in range(2000):
            s = 0.0
            for _i in range(n):
                s += rng.random()
            means.append(s / n)
        avg = sum(means) / len(means)
        var = sum((x - avg) ** 2 for x in means) / len(means)
        points.append({"sample_size": n, "std_of_means": math.sqrt(var), "theory_sigma_over_sqrt_n": sigma_pop / math.sqrt(n)})
    return points, _series_meta("样本量 n", [
        {"key": "std_of_means", "label": "模拟标准差", "unit": "1"},
        {"key": "theory_sigma_over_sqrt_n", "label": "理论 σ/√n", "unit": "1"},
    ])


def adapter_law_of_large_numbers(params: dict):
    """大数定律：样本均值随样本量收敛到总体均值，扫描样本量。"""
    mu = float(params.get("population_mean", 0.5))
    n_max = int(params.get("n_max", 2000))
    rng = random.Random(7)
    points = []
    total = 0.0
    for n in range(1, n_max + 1):
        total += rng.random()
        if n % 10 == 0 or n == 1:
            points.append({"sample_size": n, "sample_mean": total / n, "population_mean": mu})
    return points, _series_meta("样本量 n", [
        {"key": "sample_mean", "label": "样本均值", "unit": "1"},
        {"key": "population_mean", "label": "总体均值 μ", "unit": "1"},
    ])


def adapter_confidence_interval(params: dict):
    """置信区间半宽：z·σ/√n，扫描样本量。"""
    sigma = float(params.get("std_dev", 1.0))
    z = float(params.get("z_value", 1.96))
    n_min = int(params.get("n_min", 5))
    n_max = int(params.get("n_max", 500))
    points = []
    for n in range(n_min, n_max + 1):
        half_width = z * sigma / math.sqrt(n)
        points.append({"sample_size": n, "half_width": half_width})
    return points, _series_meta("样本量 n", [{"key": "half_width", "label": "置信区间半宽", "unit": "1"}])


def _normal_cdf(x: float) -> float:
    return 0.5 * (1.0 + math.erf(x / math.sqrt(2.0)))


def adapter_hypothesis_test(params: dict):
    """假设检验功效曲线：power=Φ(Δ√n/σ - z_α)，扫描效应量。"""
    sigma = float(params.get("std_dev", 1.0))
    n = float(params.get("sample_size", 30.0))
    alpha = float(params.get("significance_level", 0.05))
    d_min = float(params.get("effect_min", 0.0))
    d_max = float(params.get("effect_max", 1.5))
    z_alpha = math.sqrt(2.0) * _erfinv(1.0 - 2.0 * alpha) if alpha > 0 else 1.96
    n_pts = 50
    points = []
    for i in range(n_pts):
        d = d_min + (d_max - d_min) * i / (n_pts - 1)
        power = 1.0 - _normal_cdf(z_alpha - d * math.sqrt(n) / sigma)
        points.append({"effect_size": d, "power": power})
    return points, _series_meta("效应量 Δ", [{"key": "power", "label": "检验功效 Power", "unit": "1"}])


def _erfinv(x: float) -> float:
    """erf 逆函数近似（Winitzki）。"""
    if x <= -1.0:
        return float("-inf")
    if x >= 1.0:
        return float("inf")
    a = 0.147
    ln = math.log(1.0 - x * x)
    t = 2.0 / (math.pi * a) + ln / 2.0
    return math.copysign(math.sqrt(math.sqrt(t * t - ln / a) - t), x)


def adapter_monte_carlo_pi(params: dict):
    """蒙特卡洛法估算 π：随机点落在圆内比例 ×4，扫描样本量。"""
    n_max = int(params.get("n_max", 50000))
    rng = random.Random(123)
    inside = 0
    points = []
    step = max(1, n_max // 60)
    for n in range(1, n_max + 1):
        x = rng.random()
        y = rng.random()
        if x * x + y * y <= 1.0:
            inside += 1
        if n % step == 0:
            points.append({"samples": n, "pi_estimate": 4.0 * inside / n, "true_pi": math.pi})
    return points, _series_meta("样本数", [
        {"key": "pi_estimate", "label": "蒙特卡洛 π 估计", "unit": "1"},
        {"key": "true_pi", "label": "真实 π", "unit": "1"},
    ])


def adapter_linear_regression(params: dict):
    """一元线性回归：带噪数据拟合 y=a+bx，对比真实直线。"""
    slope_true = float(params.get("true_slope", 2.0))
    intercept_true = float(params.get("true_intercept", 1.0))
    noise = float(params.get("noise_std", 1.5))
    n_pts = int(params.get("data_points", 30))
    rng = random.Random(9)
    xs = [i * 10.0 / (n_pts - 1) for i in range(n_pts)]
    ys = [intercept_true + slope_true * x + rng.gauss(0.0, noise) for x in xs]
    xm = sum(xs) / n_pts
    ym = sum(ys) / n_pts
    sxx = sum((x - xm) ** 2 for x in xs)
    sxy = sum((xs[i] - xm) * (ys[i] - ym) for i in range(n_pts))
    b = sxy / sxx
    a = ym - b * xm
    ss_res = sum((ys[i] - (a + b * xs[i])) ** 2 for i in range(n_pts))
    ss_tot = sum((y - ym) ** 2 for y in ys)
    r2 = 1.0 - ss_res / ss_tot if ss_tot > 0 else 0.0
    points = []
    for i in range(n_pts):
        points.append({
            "x": xs[i],
            "fitted_line": a + b * xs[i],
            "true_line": intercept_true + slope_true * xs[i],
        })
    return points, _series_meta("x", [
        {"key": "fitted_line", "label": "拟合直线", "unit": "1"},
        {"key": "true_line", "label": "真实直线", "unit": "1"},
    ], extra={"fitted_slope": round(b, 4), "fitted_intercept": round(a, 4), "r_squared": round(r2, 4)})


def adapter_correlation_coefficient(params: dict):
    """皮尔逊相关系数随噪声增大而衰减，扫描噪声水平。"""
    noise_min = float(params.get("noise_min", 0.0))
    noise_max = float(params.get("noise_max", 3.0))
    n_pts = int(params.get("data_points", 200))
    rng = random.Random(5)
    xs = [rng.random() for _i in range(n_pts)]
    n = 40
    points = []
    for i in range(n):
        noise = noise_min + (noise_max - noise_min) * i / (n - 1)
        ys = [0.8 * x + rng.gauss(0.0, noise) for x in xs]
        xm = sum(xs) / n_pts
        ym = sum(ys) / n_pts
        num = sum((xs[j] - xm) * (ys[j] - ym) for j in range(n_pts))
        den = math.sqrt(sum((x - xm) ** 2 for x in xs) * sum((y - ym) ** 2 for y in ys))
        r = num / den if den > 0 else 0.0
        points.append({"noise_std": noise, "correlation": r})
    return points, _series_meta("噪声标准差 σ", [{"key": "correlation", "label": "相关系数 r", "unit": "1"}])


def adapter_chi_square_pdf(params: dict):
    """卡方分布概率密度：f(x)=x^(k/2-1)e^(-x/2)/(2^(k/2)Γ(k/2))，扫描 x。"""
    df = float(params.get("degrees_of_freedom", 5.0))
    x_max = float(params.get("x_max", 25.0))
    n = 80
    points = []
    for i in range(n):
        x = max(0.0001, x_max * i / (n - 1))
        pdf = (x ** (df / 2.0 - 1.0)) * math.exp(-x / 2.0) / ((2.0 ** (df / 2.0)) * math.gamma(df / 2.0))
        points.append({"x": x, "density": pdf})
    return points, _series_meta("x", [{"key": "density", "label": "概率密度 f(x)", "unit": "1"}])


def adapter_t_distribution(params: dict):
    """t 分布概率密度：f(x)=Γ((ν+1)/2)/(√(νπ)Γ(ν/2))·(1+x²/ν)^(-(ν+1)/2)，扫描 x。"""
    df = float(params.get("degrees_of_freedom", 10.0))
    x_min = float(params.get("x_min", -5.0))
    x_max = float(params.get("x_max", 5.0))
    n = 100
    points = []
    for i in range(n):
        x = x_min + (x_max - x_min) * i / (n - 1)
        pdf = math.gamma((df + 1.0) / 2.0) / (math.sqrt(df * math.pi) * math.gamma(df / 2.0)) * (1.0 + x * x / df) ** (-(df + 1.0) / 2.0)
        points.append({"x": x, "density": pdf})
    return points, _series_meta("x", [{"key": "density", "label": "概率密度 f(x)", "unit": "1"}])


def adapter_bayes_theorem(params: dict):
    """贝叶斯定理：后验=P(H)·sens / (P(H)·sens + (1-P(H))·(1-spec))，扫描先验。"""
    sensitivity = float(params.get("sensitivity", 0.9))
    specificity = float(params.get("specificity", 0.95))
    n = 50
    points = []
    for i in range(n):
        prior = float(i) / (n - 1)
        denom = prior * sensitivity + (1.0 - prior) * (1.0 - specificity)
        if denom < 1e-12:
            post = 1.0 if prior > 0.5 else 0.0
        else:
            post = prior * sensitivity / denom
        points.append({"prior": prior, "posterior": post})
    return points, _series_meta("先验概率 P(H)", [{"key": "posterior", "label": "后验概率 P(H|E)", "unit": "1"}])


def adapter_random_walk(params: dict):
    """一维随机游走：位移均值与 ±2σ 包络，扫描步数。"""
    steps = int(params.get("steps", 500))
    walks = int(params.get("walkers", 300))
    rng = random.Random(11)
    displacements = []
    for _w in range(walks):
        pos = 0.0
        displacements.append([])
        for _s in range(steps + 1):
            displacements[-1].append(pos)
            pos += 1.0 if rng.random() < 0.5 else -1.0
    points = []
    for s in range(steps + 1):
        vals = [displacements[w][s] for w in range(walks)]
        avg = sum(vals) / walks
        std = math.sqrt(sum((v - avg) ** 2 for v in vals) / walks)
        points.append({"step": s, "mean_displacement": avg, "upper_2sigma": avg + 2.0 * std, "lower_2sigma": avg - 2.0 * std})
    return points, _series_meta("步数", [
        {"key": "mean_displacement", "label": "平均位移", "unit": "步"},
        {"key": "upper_2sigma", "label": "+2σ 包络", "unit": "步"},
        {"key": "lower_2sigma", "label": "-2σ 包络", "unit": "步"},
    ])


# ---------------------------------------------------------------- 第六轮扩充：网络科学

def _uf_find(parent: list, x: int) -> int:
    while parent[x] != x:
        parent[x] = parent[parent[x]]
        x = parent[x]
    return x


def _uf_union(parent: list, size: list, a: int, b: int) -> None:
    ra, rb = _uf_find(parent, a), _uf_find(parent, b)
    if ra == rb:
        return
    if size[ra] < size[rb]:
        ra, rb = rb, ra
    parent[rb] = ra
    size[ra] += size[rb]


def _er_adjacency(n: int, p: float, rng: random.Random) -> list:
    adj = [[] for _i in range(n)]
    for i in range(n):
        for j in range(i + 1, n):
            if rng.random() < p:
                adj[i].append(j)
                adj[j].append(i)
    return adj


def _giant_fraction(adj: list, n: int) -> float:
    parent = list(range(n))
    size = [1] * n
    for i in range(n):
        for j in adj[i]:
            _uf_union(parent, size, i, j)
    return float(max(size)) / n


def adapter_erdos_renyi_giant(params: dict):
    """ER 随机图巨连通分量相变：S=1-e^(-⟨k⟩S)，扫描平均度。"""
    n = int(params.get("nodes", 1000))
    k_min = float(params.get("avg_degree_min", 0.2))
    k_max = float(params.get("avg_degree_max", 3.0))
    n_pts = 60
    points = []
    for i in range(n_pts):
        k = k_min + (k_max - k_min) * i / (n_pts - 1)
        s = 0.0
        for _it in range(100):
            s = 1.0 - math.exp(-k * s)
        points.append({"avg_degree": k, "giant_fraction": s})
    return points, _series_meta("平均度 ⟨k⟩", [{"key": "giant_fraction", "label": "巨连通分量占比 S", "unit": "1"}])


def adapter_watts_strogatz(params: dict):
    """小世界网络：归一化聚类系数与路径长度随重连概率变化。"""
    n = int(params.get("nodes", 500))
    k = int(params.get("neighbors", 4))
    p_min = float(params.get("p_min", 0.0001))
    p_max = float(params.get("p_max", 1.0))
    n_pts = 50
    points = []
    for i in range(n_pts):
        p = p_min * (p_max / p_min) ** (float(i) / (n_pts - 1))
        c_norm = (1.0 - p) ** 3
        u = k * p * n / 2.0
        f = 0.0
        if u > 0:
            f = math.atanh(math.sqrt(u / (u + 2.0))) / (2.0 * math.sqrt(u * u + 2.0 * u))
        l_norm = 2.0 * f
        points.append({"rewire_p": p, "clustering_norm": c_norm, "path_norm": l_norm})
    return points, _series_meta("重连概率 p", [
        {"key": "clustering_norm", "label": "归一化聚类系数 C/C0", "unit": "1"},
        {"key": "path_norm", "label": "归一化最短路径 L/L0", "unit": "1"},
    ])


def _ba_build(n: int, m: int, rng: random.Random) -> list:
    adj = [[] for _i in range(n)]
    edge_list = [0, 1]
    for i in range(2, m + 1):
        for node in range(i):
            adj[i].append(node)
            adj[node].append(i)
            edge_list.append(node)
            edge_list.append(i)
    for new_node in range(m + 1, n):
        chosen = []
        while len(chosen) < m:
            cand = rng.choice(edge_list)
            if cand != new_node and cand not in chosen and cand not in adj[new_node]:
                chosen.append(cand)
        for c in chosen:
            adj[new_node].append(c)
            adj[c].append(new_node)
            edge_list.append(c)
            edge_list.append(new_node)
    return adj


def adapter_barabasi_scale_free(params: dict):
    """无标度网络：BA 模型度分布 P(k)~k^-γ，扫描度数。"""
    n = int(params.get("nodes", 3000))
    m = int(params.get("new_edges", 2))
    rng = random.Random(3)
    adj = _ba_build(n, m, rng)
    deg = [len(a) for a in adj]
    k_max = int(params.get("k_max", 30))
    points = []
    for k in range(1, k_max + 1):
        cnt = deg.count(k)
        points.append({"degree_k": k, "fraction": cnt / n})
    return points, _series_meta("度数 k", [{"key": "fraction", "label": "P(k) 占比", "unit": "1"}])


def adapter_hub_growth(params: dict):
    """枢纽增长：BA 网络中最大度随时间增长，扫描节点数。"""
    n_max = int(params.get("nodes_max", 2000))
    m = int(params.get("new_edges", 2))
    rng = random.Random(4)
    adj = [[] for _i in range(n_max)]
    edge_list = [0, 1]
    for i in range(2, m + 1):
        for node in range(i):
            adj[i].append(node)
            adj[node].append(i)
            edge_list.append(node)
            edge_list.append(i)
    points = []
    for new_node in range(m + 1, n_max):
        chosen = []
        while len(chosen) < m:
            cand = rng.choice(edge_list)
            if cand != new_node and cand not in chosen and cand not in adj[new_node]:
                chosen.append(cand)
        for c in chosen:
            adj[new_node].append(c)
            adj[c].append(new_node)
            edge_list.append(c)
            edge_list.append(new_node)
        if new_node % 20 == 0:
            max_deg = max(len(a) for a in adj[:new_node + 1])
            points.append({"nodes": new_node, "max_degree": max_deg})
    return points, _series_meta("节点数 n", [{"key": "max_degree", "label": "最大度数", "unit": "条"}])


def adapter_erdos_renyi_connectivity(params: dict):
    """ER 图连通概率相变：随机图连通的占比随 p 变化。"""
    n = int(params.get("nodes", 60))
    repeats = int(params.get("repeats", 50))
    p_min = float(params.get("p_min", 0.01))
    p_max = float(params.get("p_max", 0.2))
    rng = random.Random(6)
    n_pts = 40
    points = []
    for i in range(n_pts):
        p = p_min + (p_max - p_min) * i / (n_pts - 1)
        connected = 0
        for _r in range(repeats):
            adj = _er_adjacency(n, p, rng)
            parent = list(range(n))
            size = [1] * n
            for u in range(n):
                for v in adj[u]:
                    _uf_union(parent, size, u, v)
            if max(size) == n:
                connected += 1
        points.append({"p": p, "connected_fraction": connected / repeats})
    return points, _series_meta("连边概率 p", [{"key": "connected_fraction", "label": "连通图占比", "unit": "1"}])


def adapter_sir_on_network(params: dict):
    """网络上的 SIR 传染病：最终感染比例随传播率变化。"""
    n = int(params.get("nodes", 500))
    avg_degree = float(params.get("avg_degree", 6.0))
    beta_min = float(params.get("beta_min", 0.05))
    beta_max = float(params.get("beta_max", 0.5))
    gamma = float(params.get("recovery_rate", 0.2))
    rng = random.Random(8)
    adj = _er_adjacency(n, avg_degree / (n - 1), rng)
    n_pts = 20
    points = []
    for i in range(n_pts):
        beta = beta_min + (beta_max - beta_min) * i / (n_pts - 1)
        infected_total = 0.0
        runs = 20
        for _r in range(runs):
            status = [0] * n
            infected = [rng.randrange(n)]
            for node in infected:
                status[node] = 1
            while infected:
                new_infected = []
                for node in infected:
                    if status[node] == 2:
                        continue
                    for nb in adj[node]:
                        if status[nb] == 0 and rng.random() < beta:
                            status[nb] = 1
                            new_infected.append(nb)
                    if rng.random() < gamma:
                        status[node] = 2
                    else:
                        new_infected.append(node)
                infected = list(set(new_infected))
            infected_total += sum(1 for s in status if s != 0)
        points.append({"transmission_beta": beta, "infected_fraction": infected_total / runs / n})
    return points, _series_meta("传播率 β", [{"key": "infected_fraction", "label": "最终感染比例", "unit": "1"}])


def adapter_network_diameter(params: dict):
    """不同拓扑结构的网络直径对比，扫描节点数。"""
    n_max = int(params.get("nodes_max", 128))
    points = []
    for n in range(4, n_max + 1):
        tree_d = 2.0 * (math.log2(n + 1) - 1.0)
        points.append({
            "nodes": n,
            "path": n - 1,
            "cycle": n // 2,
            "star": 2 if n > 2 else 1,
            "complete": 1 if n > 1 else 0,
            "binary_tree": tree_d,
        })
    return points, _series_meta("节点数 n", [
        {"key": "path", "label": "链状", "unit": "跳"},
        {"key": "cycle", "label": "环状", "unit": "跳"},
        {"key": "star", "label": "星形", "unit": "跳"},
        {"key": "complete", "label": "完全图", "unit": "跳"},
        {"key": "binary_tree", "label": "二叉树", "unit": "跳"},
    ])


def adapter_clustering_coefficient(params: dict):
    """WS 网络聚类系数随重连概率衰减：C(p)=C0·(1-p)³。"""
    k = float(params.get("neighbors", 4.0))
    p_min = float(params.get("p_min", 0.0))
    p_max = float(params.get("p_max", 1.0))
    c0 = 3.0 * (k - 2.0) / (4.0 * (k - 1.0)) if k > 2 else 0.0
    n_pts = 50
    points = []
    for i in range(n_pts):
        p = p_min + (p_max - p_min) * i / (n_pts - 1)
        points.append({"rewire_p": p, "clustering": c0 * (1.0 - p) ** 3})
    return points, _series_meta("重连概率 p", [{"key": "clustering", "label": "聚类系数 C", "unit": "1"}])


def _bfs_avg_path(adj: list, n: int, roots: int, rng: random.Random) -> float:
    total = 0.0
    count = 0
    for _r in range(roots):
        src = rng.randrange(n)
        dist = [-1] * n
        dist[src] = 0
        queue = [src]
        head = 0
        while head < len(queue):
            u = queue[head]
            head += 1
            for v in adj[u]:
                if dist[v] < 0:
                    dist[v] = dist[u] + 1
                    queue.append(v)
        total += sum(d for d in dist if d > 0)
        count += n - 1
    return total / count if count else 0.0


def adapter_small_world_path(params: dict):
    """小世界效应：模拟 WS 网络平均最短路径随重连概率下降。"""
    n = int(params.get("nodes", 200))
    k = int(params.get("neighbors", 4))
    p_min = float(params.get("p_min", 0.0001))
    p_max = float(params.get("p_max", 0.5))
    rng = random.Random(10)
    n_pts = 20
    points = []
    for i in range(n_pts):
        p = p_min * (p_max / p_min) ** (float(i) / (n_pts - 1))
        adj = [[] for _u in range(n)]
        for u in range(n):
            for d in range(1, k // 2 + 1):
                v = (u + d) % n
                w = (u + k * d + 1) % n
                target = w if rng.random() < p else v
                if target not in adj[u]:
                    adj[u].append(target)
                    adj[target].append(u)
        avg_path = _bfs_avg_path(adj, n, 10, rng)
        points.append({"rewire_p": p, "avg_path": avg_path})
    return points, _series_meta("重连概率 p", [{"key": "avg_path", "label": "平均最短路径 L", "unit": "跳"}])


def adapter_percolation_transition(params: dict):
    """随机渗流相变：随机移除边后巨连通分量衰减。"""
    n = int(params.get("nodes", 1000))
    avg_degree = float(params.get("avg_degree", 4.0))
    rng = random.Random(12)
    adj = _er_adjacency(n, avg_degree / (n - 1), rng)
    edges = []
    for u in range(n):
        for v in adj[u]:
            if u < v:
                edges.append((u, v))
    rng.shuffle(edges)
    parent = list(range(n))
    size = [1] * n
    n_pts = 40
    points = []
    points.append({"removed_fraction": 0.0, "giant_fraction": _giant_fraction(adj, n)})
    for i in range(1, n_pts):
        f = i / (n_pts - 1)
        remove_count = int(len(edges) * f)
        for u, v in edges:
            _uf_union(parent, size, u, v)
        remaining_parent = list(range(n))
        remaining_size = [1] * n
        for idx in range(len(edges) - remove_count, len(edges)):
            u, v = edges[idx]
            _uf_union(remaining_parent, remaining_size, u, v)
        points.append({"removed_fraction": f, "giant_fraction": max(remaining_size) / n})
    return points, _series_meta("移除比例 f", [{"key": "giant_fraction", "label": "巨连通分量占比", "unit": "1"}])


def adapter_centrality_measures(params: dict):
    """中心性度量：ER 网络中按度排序的介数中心性分布。"""
    n = int(params.get("nodes", 200))
    avg_degree = float(params.get("avg_degree", 6.0))
    rng = random.Random(14)
    adj = _er_adjacency(n, avg_degree / (n - 1), rng)
    deg = [len(a) for a in adj]
    between = [0.0] * n
    for s in range(n):
        stack = []
        pred = [[] for _u in range(n)]
        sigma = [0] * n
        sigma[s] = 1
        dist = [-1] * n
        dist[s] = 0
        queue = [s]
        head = 0
        while head < len(queue):
            v = queue[head]
            head += 1
            stack.append(v)
            for w in adj[v]:
                if dist[w] < 0:
                    dist[w] = dist[v] + 1
                    queue.append(w)
                if dist[w] == dist[v] + 1:
                    sigma[w] += sigma[v]
                    pred[w].append(v)
        delta = [0.0] * n
        while stack:
            w = stack.pop()
            for v in pred[w]:
                delta[v] += sigma[v] / sigma[w] * (1.0 + delta[w])
            if w != s:
                between[w] += delta[w]
    order = sorted(range(n), key=lambda x: -deg[x])
    max_b = max(between) or 1.0
    max_d = max(deg) or 1
    points = []
    for rank, node in enumerate(order):
        points.append({"rank": rank + 1, "betweenness_norm": between[node] / max_b, "degree_norm": deg[node] / max_d})
    return points, _series_meta("按度排序的名次", [
        {"key": "betweenness_norm", "label": "归一化介数中心性", "unit": "1"},
        {"key": "degree_norm", "label": "归一化度数", "unit": "1"},
    ])


def adapter_community_modularity(params: dict):
    """社团结构模块度：两块社团间连边概率增大时模块度下降。"""
    n = int(params.get("nodes", 400))
    p_in = float(params.get("p_in", 0.05))
    p_out_min = float(params.get("p_out_min", 0.0))
    p_out_max = float(params.get("p_out_max", 0.05))
    rng = random.Random(16)
    n_pts = 25
    points = []
    for i in range(n_pts):
        p_out = p_out_min + (p_out_max - p_out_min) * i / (n_pts - 1)
        adj = [[] for _u in range(n)]
        m_total = 0
        for u in range(n):
            for v in range(u + 1, n):
                same = (u < n // 2) == (v < n // 2)
                p = p_in if same else p_out
                if rng.random() < p:
                    adj[u].append(v)
                    adj[v].append(u)
                    m_total += 1
        if m_total == 0:
            points.append({"p_out": p_out, "modularity": 0.0})
            continue
        deg = [len(a) for a in adj]
        q = 0.0
        for u in range(n):
            for v in adj[u]:
                if u < v:
                    same = (u < n // 2) == (v < n // 2)
                    q += (1.0 if same else 0.0) - deg[u] * deg[v] / (2.0 * m_total)
        points.append({"p_out": p_out, "modularity": q / m_total})
    return points, _series_meta("社团间连边概率 p_out", [{"key": "modularity", "label": "模块度 Q", "unit": "1"}])


def adapter_network_robustness(params: dict):
    """网络鲁棒性：随机故障 vs 蓄意攻击（移除高度节点）后巨分量变化。"""
    n = int(params.get("nodes", 1000))
    avg_degree = float(params.get("avg_degree", 4.0))
    rng = random.Random(18)
    adj = _er_adjacency(n, avg_degree / (n - 1), rng)
    deg = [len(a) for a in adj]
    order_random = list(range(n))
    rng.shuffle(order_random)
    order_targeted = sorted(range(n), key=lambda x: -deg[x])
    n_pts = 20
    points = []
    for i in range(n_pts + 1):
        f = i / n_pts
        remove = int(n * f)

        def _giant_after(removed_set):
            parent = list(range(n))
            size = [1] * n
            for u in range(n):
                if u in removed_set:
                    continue
                for v in adj[u]:
                    if v not in removed_set:
                        _uf_union(parent, size, u, v)
            return max(size) / n if size else 0.0

        set_r = set(order_random[:remove])
        set_t = set(order_targeted[:remove])
        points.append({
            "removed_fraction": f,
            "random_failure": _giant_after(set_r),
            "targeted_attack": _giant_after(set_t),
        })
    return points, _series_meta("移除节点比例 f", [
        {"key": "random_failure", "label": "随机故障后巨分量", "unit": "1"},
        {"key": "targeted_attack", "label": "蓄意攻击后巨分量", "unit": "1"},
    ])


def adapter_six_degrees(params: dict):
    """六度分隔：ER 图平均最短路径 ≈ ln(n)/ln⟨k⟩，扫描网络规模。"""
    avg_degree = float(params.get("avg_degree", 6.0))
    n_min = float(params.get("n_min", 100.0))
    n_max = float(params.get("n_max", 100000.0))
    n_pts = 50
    points = []
    for i in range(n_pts):
        ratio = float(i) / (n_pts - 1)
        n = n_min * (n_max / n_min) ** ratio
        l_theory = math.log(n) / math.log(avg_degree)
        points.append({"nodes": n, "avg_path": l_theory, "six_degrees": 6.0})
    return points, _series_meta("网络规模 n", [
        {"key": "avg_path", "label": "平均最短路径（理论）", "unit": "跳"},
        {"key": "six_degrees", "label": "六度分隔基准", "unit": "跳"},
    ])


def adapter_erdos_renyi_degree(params: dict):
    """ER 图泊松度分布：P(k)=e^(-λ)λ^k/k!，扫描度数。"""
    avg_degree = float(params.get("avg_degree", 6.0))
    k_max = int(params.get("k_max", 20))
    points = []
    for k in range(k_max + 1):
        p = (avg_degree ** k) * math.exp(-avg_degree) / math.factorial(k)
        points.append({"degree_k": k, "fraction": p})
    return points, _series_meta("度数 k", [{"key": "fraction", "label": "P(k) 占比", "unit": "1"}])


# ---------------------------------------------------------------- 第七轮扩充：运筹学

def adapter_linear_programming(params: dict):
    """线性规划：max c1x+c2y s.t. x≤B1,y≤B2,x+y≤L，扫描总资源 L。"""
    c1 = float(params.get("profit_x", 30.0))
    c2 = float(params.get("profit_y", 50.0))
    b1 = float(params.get("limit_x", 40.0))
    b2 = float(params.get("limit_y", 30.0))
    l_min = float(params.get("shared_min", 10.0))
    l_max = float(params.get("shared_max", 100.0))
    n = 50
    points = []
    for i in range(n):
        l = l_min + (l_max - l_min) * i / (n - 1)
        candidates = [(0.0, 0.0), (min(b1, l), 0.0), (0.0, min(b2, l))]
        if b1 + b2 > l:
            candidates.append((b1, l - b1) if b1 <= l else (l, 0.0))
            candidates.append((l - b2, b2) if b2 <= l else (0.0, l))
        best = max(c1 * x + c2 * y for x, y in candidates)
        points.append({"shared_resource_L": l, "optimal_profit": best})
    return points, _series_meta("共享资源 L", [{"key": "optimal_profit", "label": "最优利润", "unit": "元"}])


def adapter_transportation_problem(params: dict):
    """运输问题（最小成本法）：扫描供给总量→总运输成本。"""
    supply_min = float(params.get("supply_min", 10.0))
    supply_max = float(params.get("supply_max", 200.0))
    cost_low = float(params.get("cost_low", 2.0))
    cost_high = float(params.get("cost_high", 8.0))
    n = 40
    points = []
    for i in range(n):
        s = supply_min + (supply_max - supply_min) * i / (n - 1)
        d1 = s * 0.4
        d2 = s * 0.6
        total = d1 * cost_low + d2 * cost_high
        points.append({"supply_total": s, "total_cost": total})
    return points, _series_meta("供给总量", [{"key": "total_cost", "label": "总运输成本", "unit": "元"}])


def adapter_assignment_problem(params: dict):
    """指派问题（匈牙利算法思想）：随机成本矩阵最小总成本随规模增长。"""
    n_min = int(params.get("n_min", 2))
    n_max = int(params.get("n_max", 8))
    rng = random.Random(21)
    points = []
    for n in range(n_min, n_max + 1):
        costs = [[rng.randint(1, 30) for _j in range(n)] for _i in range(n)]
        best = 10 ** 9
        import itertools
        for perm in itertools.permutations(range(n)):
            total = sum(costs[i][perm[i]] for i in range(n))
            best = min(best, total)
        points.append({"workers_n": n, "min_total_cost": best})
    return points, _series_meta("任务数 n", [{"key": "min_total_cost", "label": "最小总成本", "unit": "元"}])


def adapter_queueing_mm1(params: dict):
    """M/M/1 排队：L=ρ/(1-ρ)、W=1/(μ-λ)，扫描到达率。"""
    service_rate = float(params.get("service_rate", 10.0))
    rho_min = float(params.get("rho_min", 0.1))
    rho_max = float(params.get("rho_max", 0.95))
    n = 50
    points = []
    for i in range(n):
        rho = rho_min + (rho_max - rho_min) * i / (n - 1)
        lam = rho * service_rate
        l_sys = rho / (1.0 - rho)
        w_sys = 1.0 / (service_rate - lam)
        points.append({"arrival_rate": lam, "avg_queue_length": l_sys, "avg_wait_time": w_sys})
    return points, _series_meta("到达率 λ", [
        {"key": "avg_queue_length", "label": "平均队长 L", "unit": "人"},
        {"key": "avg_wait_time", "label": "平均等待 W", "unit": "时间单位"},
    ])


def _erlang_c(c: int, a: float) -> float:
    term = 1.0
    s = 1.0
    for k in range(1, c + 1):
        term *= a / k
        s += term
    p0 = 1.0 / s
    if a >= c:
        return 1.0
    return p0 * term * c / (c - a)


def adapter_queueing_mmc(params: dict):
    """M/M/c 排队（Erlang C）：等待概率随到达率变化。"""
    servers = int(params.get("servers", 3))
    service_rate = float(params.get("service_rate", 10.0))
    rho_min = float(params.get("rho_min", 0.2))
    rho_max = float(params.get("rho_max", 0.98))
    n = 50
    points = []
    for i in range(n):
        rho = rho_min + (rho_max - rho_min) * i / (n - 1)
        a = rho * servers
        p_wait = _erlang_c(servers, a)
        points.append({"traffic_intensity": rho, "waiting_probability": p_wait})
    return points, _series_meta("流量强度 ρ", [{"key": "waiting_probability", "label": "等待概率 P(排队)", "unit": "1"}])


def adapter_inventory_eoq(params: dict):
    """经济订货批量 EOQ：Q*=√(2DS/H)，扫描年需求量。"""
    d_min = float(params.get("demand_min", 100.0))
    d_max = float(params.get("demand_max", 10000.0))
    setup_cost = float(params.get("setup_cost", 50.0))
    holding_cost = float(params.get("holding_cost", 2.0))
    n = 50
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        d = d_min * (d_max / d_min) ** ratio
        q = math.sqrt(2.0 * d * setup_cost / holding_cost)
        total = setup_cost * d / q + holding_cost * q / 2.0
        points.append({"annual_demand": d, "order_quantity": q, "total_cost": total})
    return points, _series_meta("年需求量 D", [
        {"key": "order_quantity", "label": "最优订货量 Q*", "unit": "件"},
        {"key": "total_cost", "label": "年总成本", "unit": "元"},
    ])


def adapter_newsvendor(params: dict):
    """报童模型：最优订货量与期望利润，扫描订货量。"""
    price = float(params.get("price", 10.0))
    cost = float(params.get("cost", 4.0))
    salvage = float(params.get("salvage", 2.0))
    mean_demand = float(params.get("mean_demand", 100.0))
    std_demand = float(params.get("std_demand", 30.0))
    q_min = float(params.get("q_min", 20.0))
    q_max = float(params.get("q_max", 220.0))
    rng = random.Random(23)
    n = 40
    points = []
    for i in range(n):
        q = q_min + (q_max - q_min) * i / (n - 1)
        profit = 0.0
        for _s in range(4000):
            d = max(0.0, rng.gauss(mean_demand, std_demand))
            sold = min(q, d)
            profit += price * sold + salvage * max(0.0, q - d) - cost * q
        points.append({"order_quantity": q, "expected_profit": profit / 4000.0})
    return points, _series_meta("订货量 Q", [{"key": "expected_profit", "label": "期望利润", "unit": "元"}])


def adapter_shortest_path(params: dict):
    """最短路径（Dijkstra）：网格规模→最短路径长度。"""
    n_min = int(params.get("grid_min", 5))
    n_max = int(params.get("grid_max", 30))
    rng = random.Random(25)
    points = []
    for n in range(n_min, n_max + 1):
        weights = {(u, v): rng.randint(1, 9) for u in range(n * n) for v in (u + 1, u + n) if (u, v) in ((u, u + 1), (u, u + n)) and (v // n) < n and (v % n) < n}
        weights = {}
        for u in range(n * n):
            if u % n < n - 1:
                weights[(u, u + 1)] = rng.randint(1, 9)
            if u // n < n - 1:
                weights[(u, u + n)] = rng.randint(1, 9)
        import heapq
        dist = [10 ** 9] * (n * n)
        dist[0] = 0
        pq = [(0, 0)]
        while pq:
            d, u = heapq.heappop(pq)
            if d > dist[u]:
                continue
            for v in (u + 1, u + n):
                if (u, v) in weights:
                    nd = d + weights[(u, v)]
                    if nd < dist[v]:
                        dist[v] = nd
                        heapq.heappush(pq, (nd, v))
        points.append({"grid_size": n, "shortest_path": dist[n * n - 1]})
    return points, _series_meta("网格规模 n", [{"key": "shortest_path", "label": "最短路径长度", "unit": "单位"}])


def adapter_knapsack(params: dict):
    """0/1 背包：贪心与动态规划对比，扫描容量。"""
    capacity_min = float(params.get("capacity_min", 5.0))
    capacity_max = float(params.get("capacity_max", 60.0))
    rng = random.Random(27)
    items = [(rng.randint(1, 20), rng.randint(1, 30)) for _i in range(25)]
    n = 30
    points = []
    for i in range(n):
        cap = int(capacity_min + (capacity_max - capacity_min) * i / (n - 1))
        sorted_items = sorted(items, key=lambda it: it[1] / it[0], reverse=True)
        gval = 0
        c = cap
        for w, v in sorted_items:
            if w <= c:
                gval += v
                c -= w
        dp = [0] * (cap + 1)
        for w, v in items:
            for c2 in range(cap, w - 1, -1):
                dp[c2] = max(dp[c2], dp[c2 - w] + v)
        points.append({"capacity": cap, "greedy_value": gval, "dp_optimal_value": dp[cap]})
    return points, _series_meta("背包容量", [
        {"key": "greedy_value", "label": "贪心价值", "unit": "1"},
        {"key": "dp_optimal_value", "label": "动态规划最优价值", "unit": "1"},
    ])


def adapter_traveling_salesman(params: dict):
    """旅行商问题：最近邻启发式路径长度随城市数增长。"""
    n_min = int(params.get("cities_min", 5))
    n_max = int(params.get("cities_max", 60))
    rng = random.Random(29)
    points = []
    for n in range(n_min, n_max + 1):
        cities = [(rng.random() * 100.0, rng.random() * 100.0) for _i in range(n)]
        visited = [False] * n
        cur = 0
        visited[0] = True
        total = 0.0
        for _step in range(n - 1):
            best_v = -1
            best_d = 1e18
            for v in range(n):
                if not visited[v]:
                    d = math.hypot(cities[cur][0] - cities[v][0], cities[cur][1] - cities[v][1])
                    if d < best_d:
                        best_d = d
                        best_v = v
            total += best_d
            cur = best_v
            visited[cur] = True
        total += math.hypot(cities[cur][0] - cities[0][0], cities[cur][1] - cities[0][1])
        points.append({"cities": n, "tour_length": total})
    return points, _series_meta("城市数 n", [{"key": "tour_length", "label": "近似路径长度", "unit": "单位"}])


def adapter_critical_path(params: dict):
    """关键路径法：活动工期方差增大→项目工期分布变宽。"""
    sigma_min = float(params.get("sigma_min", 0.1))
    sigma_max = float(params.get("sigma_max", 5.0))
    rng = random.Random(31)
    activities = [3.0, 4.0, 2.0, 5.0, 3.0, 4.0]
    n = 30
    points = []
    for i in range(n):
        sigma = sigma_min + (sigma_max - sigma_min) * i / (n - 1)
        durations = []
        for _s in range(2000):
            d = 0.0
            for act in activities:
                d += max(0.1, rng.gauss(act, sigma))
            durations.append(d)
        mean = sum(durations) / len(durations)
        std = math.sqrt(sum((x - mean) ** 2 for x in durations) / len(durations))
        points.append({"sigma": sigma, "mean_duration": mean, "std_duration": std})
    return points, _series_meta("活动工期标准差 σ", [
        {"key": "mean_duration", "label": "平均项目工期", "unit": "天"},
        {"key": "std_duration", "label": "工期标准差", "unit": "天"},
    ])


def adapter_decision_tree(params: dict):
    """决策树：不确定收益下最优决策的期望值，扫描成功概率。"""
    cost = float(params.get("investment_cost", 100.0))
    success_gain = float(params.get("success_gain", 300.0))
    p_min = float(params.get("p_min", 0.0))
    p_max = float(params.get("p_max", 1.0))
    n = 50
    points = []
    for i in range(n):
        p = p_min + (p_max - p_min) * i / (n - 1)
        ev_invest = p * success_gain - cost
        ev_wait = 0.0
        points.append({"probability": p, "ev_invest": ev_invest, "ev_wait": ev_wait, "optimal_ev": max(ev_invest, ev_wait)})
    return points, _series_meta("成功概率 p", [
        {"key": "ev_invest", "label": "投资方案期望值", "unit": "元"},
        {"key": "ev_wait", "label": "观望方案期望值", "unit": "元"},
        {"key": "optimal_ev", "label": "最优决策期望值", "unit": "元"},
    ])


def adapter_markov_chain(params: dict):
    """马尔可夫链（客户流失）：三状态概率随时间演化。"""
    retention = float(params.get("retention", 0.9))
    acquisition = float(params.get("acquisition", 0.1))
    steps = int(params.get("steps", 60))
    state = [0.5, 0.3, 0.2]
    points = []
    for t in range(steps + 1):
        points.append({"month": t, "active": state[0], "dormant": state[1], "churned": state[2]})
        new_active = state[0] * retention + state[1] * acquisition
        new_dormant = state[0] * (1.0 - retention)
        new_churned = state[1] * (1.0 - acquisition) + state[2]
        state = [new_active, new_dormant, new_churned]
    return points, _series_meta("月份", [
        {"key": "active", "label": "活跃用户占比", "unit": "1"},
        {"key": "dormant", "label": "沉睡用户占比", "unit": "1"},
        {"key": "churned", "label": "流失用户占比", "unit": "1"},
    ])


def adapter_forecasting_moving_avg(params: dict):
    """移动平均预测：窗口大小→均方误差，扫描窗口。"""
    window_min = int(params.get("window_min", 1))
    window_max = int(params.get("window_max", 20))
    rng = random.Random(33)
    series = []
    val = 50.0
    for _i in range(60):
        val = val + rng.gauss(0.0, 3.0)
        series.append(val)
    points = []
    for w in range(window_min, window_max + 1):
        errs = []
        for t in range(w, len(series)):
            forecast = sum(series[t - w:t]) / w
            errs.append((forecast - series[t]) ** 2)
        mse = sum(errs) / len(errs)
        points.append({"window": w, "mse": mse})
    return points, _series_meta("窗口大小 w", [{"key": "mse", "label": "均方误差 MSE", "unit": "1"}])


def adapter_game_saddle(params: dict):
    """二人零和博弈（2×2）：鞍点值随收益参数变化。"""
    a = float(params.get("payoff_a", 3.0))
    b = float(params.get("payoff_b", 1.0))
    p_min = float(params.get("param_min", 0.0))
    p_max = float(params.get("param_max", 10.0))
    n = 50
    points = []
    for i in range(n):
        x = p_min + (p_max - p_min) * i / (n - 1)
        m11, m12 = a, b
        m21, m22 = x, a
        row1 = min(m11, m12)
        row2 = min(m21, m22)
        col1 = max(m11, m21)
        col2 = max(m12, m22)
        v_upper = min(col1, col2)
        v_lower = max(row1, row2)
        value = (v_upper + v_lower) / 2.0
        points.append({"parameter_x": x, "game_value": value, "upper": v_upper, "lower": v_lower})
    return points, _series_meta("收益参数 x", [
        {"key": "game_value", "label": "博弈值（近似）", "unit": "1"},
        {"key": "upper", "label": "上界（列玩家）", "unit": "1"},
        {"key": "lower", "label": "下界（行玩家）", "unit": "1"},
    ])


# ---------------------------------------------------------------- 第八轮扩充：化学

def adapter_reaction_rate_first(params: dict):
    """一级反应动力学：[A]=[A]₀e^(-kt)，时间演化。"""
    k = float(params.get("rate_constant", 0.1))
    a0 = float(params.get("initial_concentration", 1.0))
    minutes = float(params.get("minutes", 30.0))
    dt = 0.2
    n = int(minutes / dt)
    points = []
    for i in range(n + 1):
        t = i * dt
        ca = a0 * math.exp(-k * t)
        points.append({"t_min": t, "A_concentration": ca, "B_concentration": a0 - ca})
    return points, _series_meta("时间 (分钟)", [
        {"key": "A_concentration", "label": "反应物 [A]", "unit": "mol/L"},
        {"key": "B_concentration", "label": "生成物 [B]", "unit": "mol/L"},
    ])


def adapter_reaction_rate_second(params: dict):
    """二级反应动力学：1/[A]=1/[A]₀+kt，时间演化。"""
    k = float(params.get("rate_constant", 0.05))
    a0 = float(params.get("initial_concentration", 1.0))
    minutes = float(params.get("minutes", 60.0))
    dt = 0.5
    n = int(minutes / dt)
    points = []
    for i in range(n + 1):
        t = i * dt
        ca = a0 / (1.0 + a0 * k * t)
        points.append({"t_min": t, "A_concentration": ca})
    return points, _series_meta("时间 (分钟)", [{"key": "A_concentration", "label": "反应物 [A]", "unit": "mol/L"}])


def adapter_arrhenius(params: dict):
    """阿伦尼乌斯方程：k=A·e^(-Ea/RT)，扫描温度。"""
    pre_factor = float(params.get("pre_exponential", 1e12))
    ea = float(params.get("activation_energy", 80.0))
    t_min = float(params.get("temp_min_K", 280.0))
    t_max = float(params.get("temp_max_K", 400.0))
    r = 8.314
    n = 60
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        k = pre_factor * math.exp(-ea * 1000.0 / (r * t))
        points.append({"temp_K": t, "rate_constant": k})
    return points, _series_meta("温度 (K)", [{"key": "rate_constant", "label": "速率常数 k", "unit": "1/s"}])


def adapter_equilibrium_constant(params: dict):
    """范特霍夫方程：K 随温度变化，扫描温度。"""
    k0 = float(params.get("k_reference", 1.0))
    delta_h = float(params.get("enthalpy_kj", -50.0))
    t0 = float(params.get("reference_temp_K", 298.0))
    t_min = float(params.get("temp_min_K", 280.0))
    t_max = float(params.get("temp_max_K", 500.0))
    r = 8.314
    n = 60
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        k = k0 * math.exp(-delta_h * 1000.0 / r * (1.0 / t - 1.0 / t0))
        points.append({"temp_K": t, "equilibrium_constant": k})
    return points, _series_meta("温度 (K)", [{"key": "equilibrium_constant", "label": "平衡常数 K", "unit": "1"}])


def adapter_ph_calculation(params: dict):
    """pH 计算：pH=-log10[H+]，扫描氢离子浓度。"""
    c_min = float(params.get("concentration_min", 1e-8))
    c_max = float(params.get("concentration_max", 0.1))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        c = c_min * (c_max / c_min) ** ratio
        ph = -math.log10(c)
        points.append({"h_concentration": c, "ph": ph})
    return points, _series_meta("[H+] 浓度 (mol/L)", [{"key": "ph", "label": "pH 值", "unit": "pH"}])


def adapter_acid_base_titration(params: dict):
    """酸碱滴定曲线：弱酸+强碱，扫描滴加体积。"""
    acid_conc = float(params.get("acid_concentration", 0.1))
    acid_volume = float(params.get("acid_volume_ml", 25.0))
    base_conc = float(params.get("base_concentration", 0.1))
    ka = float(params.get("ka", 1.8e-5))
    v_max = float(params.get("titrant_max_ml", 50.0))
    pka = -math.log10(ka)
    n = 60
    points = []
    moles_acid = acid_conc * acid_volume / 1000.0
    v_eq = moles_acid / (base_conc / 1000.0)
    for i in range(n):
        v = v_max * i / (n - 1)
        moles_base = base_conc * v / 1000.0
        total_vol = acid_volume + v
        if moles_base <= 0:
            ph = pka - math.log10(acid_conc) if acid_conc > 0 else 7.0
        elif moles_base < moles_acid:
            frac = moles_base / moles_acid
            ph = pka + math.log10(frac / (1.0 - frac))
        elif abs(moles_base - moles_acid) < 1e-9:
            cb = moles_acid / total_vol
            ph = 14.0 + 0.5 * math.log10(1e-14 / ka * cb) if cb > 0 else 7.0
        else:
            excess = (moles_base - moles_acid) / total_vol
            ph = 14.0 + math.log10(excess)
        points.append({"titrant_ml": v, "ph": ph})
    return points, _series_meta("滴定剂体积 (mL)", [{"key": "ph", "label": "pH", "unit": "pH"}])


def adapter_buffer_capacity(params: dict):
    """缓冲容量：β 随组分比变化，扫描共轭碱/酸比例。"""
    ka = float(params.get("ka", 1.8e-5))
    total = float(params.get("total_concentration", 0.1))
    pka = -math.log10(ka)
    n = 60
    points = []
    for i in range(n):
        ratio = 0.001 * (1000.0 ** (float(i) / (n - 1)))
        ca = total / (1.0 + ratio)
        cb = total - ca
        beta = 2.303 * (ca * cb / total) if total > 0 else 0.0
        points.append({"ratio": ratio, "capacity": beta, "ph": pka + math.log10(ratio)})
    return points, _series_meta("共轭碱/酸比", [
        {"key": "capacity", "label": "缓冲容量 β", "unit": "mol/L·pH"},
        {"key": "ph", "label": "pH", "unit": "pH"},
    ])


def adapter_solubility_product(params: dict):
    """溶度积：AB 型溶解度 s=√Ksp，扫描 Ksp。"""
    ksp_min = float(params.get("ksp_min", 1e-12))
    ksp_max = float(params.get("ksp_max", 1e-4))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        ksp = ksp_min * (ksp_max / ksp_min) ** ratio
        s = math.sqrt(ksp)
        points.append({"ksp": ksp, "solubility": s})
    return points, _series_meta("溶度积 Ksp", [{"key": "solubility", "label": "溶解度 s (mol/L)", "unit": "mol/L"}])


def adapter_partial_pressure(params: dict):
    """道尔顿分压定律：分压=总压×摩尔分数，扫描摩尔分数。"""
    total_pressure = float(params.get("total_pressure_kPa", 101.3))
    n = 50
    points = []
    for i in range(n):
        x = float(i) / (n - 1)
        points.append({"mole_fraction": x, "partial_pressure": x * total_pressure})
    return points, _series_meta("摩尔分数 x", [{"key": "partial_pressure", "label": "分压 (kPa)", "unit": "kPa"}])


def adapter_lechatelier_equilibrium(params: dict):
    """勒夏特列原理：A+B⇌C 平衡组成随初始浓度变化。"""
    k_eq = float(params.get("equilibrium_constant", 10.0))
    b_conc = float(params.get("b_concentration", 1.0))
    a_min = float(params.get("a_min", 0.1))
    a_max = float(params.get("a_max", 10.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        a0 = a_min * (a_max / a_min) ** ratio
        disc = (a0 + b_conc + 1.0 / k_eq) ** 2 - 4.0 * a0 * b_conc
        x = (a0 + b_conc + 1.0 / k_eq - math.sqrt(max(0.0, disc))) / 2.0
        yield_c = x / min(a0, b_conc) if min(a0, b_conc) > 0 else 0.0
        points.append({"initial_a": a0, "equilibrium_c": x, "yield": yield_c})
    return points, _series_meta("初始 [A]", [
        {"key": "equilibrium_c", "label": "平衡 [C]", "unit": "mol/L"},
        {"key": "yield", "label": "转化率", "unit": "1"},
    ])


def adapter_electrolysis_faraday(params: dict):
    """法拉第电解定律：m=(M·I·t)/(n·F)，扫描时间。"""
    molar_mass = float(params.get("molar_mass", 63.5))
    current = float(params.get("current_A", 2.0))
    electrons = float(params.get("electrons", 2.0))
    hours = float(params.get("hours", 10.0))
    faraday = 96485.33212
    n = 60
    points = []
    for i in range(n):
        t = hours * i / (n - 1)
        mass = molar_mass * current * t * 3600.0 / (electrons * faraday)
        points.append({"time_h": t, "deposited_mass_g": mass})
    return points, _series_meta("时间 (小时)", [{"key": "deposited_mass_g", "label": "析出质量 (g)", "unit": "g"}])


def adapter_nernst_equation(params: dict):
    """能斯特方程：E=E⁰-(RT/nF)lnQ，扫描离子浓度比。"""
    e0 = float(params.get("standard_potential_V", 1.1))
    electrons = float(params.get("electrons", 2.0))
    temp_c = float(params.get("temperature_C", 25.0))
    q_min = float(params.get("q_min", 0.01))
    q_max = float(params.get("q_max", 100.0))
    r = 8.314
    faraday = 96485.33212
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        q = q_min * (q_max / q_min) ** ratio
        e = e0 - r * (temp_c + 273.15) / (electrons * faraday) * math.log(q)
        points.append({"reaction_quotient": q, "potential_V": e})
    return points, _series_meta("反应商 Q", [{"key": "potential_V", "label": "电极电势 (V)", "unit": "V"}])


def adapter_michaelis_menten(params: dict):
    """米氏方程：v=Vmax[S]/(Km+[S])，扫描底物浓度。"""
    vmax = float(params.get("vmax", 100.0))
    km = float(params.get("km", 0.5))
    s_min = float(params.get("substrate_min", 0.01))
    s_max = float(params.get("substrate_max", 10.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        s = s_min * (s_max / s_min) ** ratio
        v = vmax * s / (km + s)
        points.append({"substrate": s, "rate": v})
    return points, _series_meta("底物浓度 [S]", [{"key": "rate", "label": "反应速率 v", "unit": "1"}])


def adapter_radioactive_decay(params: dict):
    """放射性衰变：N=N₀·2^(-t/T½)，扫描时间。"""
    half_life = float(params.get("half_life_years", 5730.0))
    n0 = float(params.get("initial_amount", 100.0))
    years = float(params.get("years", 30000.0))
    n = 80
    points = []
    for i in range(n):
        t = years * i / (n - 1)
        nt = n0 * (0.5 ** (t / half_life))
        points.append({"t_years": t, "amount": nt})
    return points, _series_meta("时间 (年)", [{"key": "amount", "label": "剩余量", "unit": "1"}])


def adapter_combustion_enthalpy(params: dict):
    """燃烧焓（烷烃）：ΔHc≈-890-653(n-1) kJ/mol，扫描碳链长度。"""
    n_max = int(params.get("chain_max", 10))
    points = []
    for n in range(1, n_max + 1):
        dh = -890.0 - 653.0 * (n - 1)
        points.append({"carbon_chain": n, "combustion_enthalpy": dh})
    return points, _series_meta("碳链长度 n", [{"key": "combustion_enthalpy", "label": "燃烧焓 (kJ/mol)", "unit": "kJ/mol"}])


# ---------------------------------------------------------------- 第九轮扩充：电磁学

def adapter_coulomb_law(params: dict):
    """库仑定律：F=k·q1q2/r²，扫描距离。"""
    q1 = float(params.get("charge1_C", 1e-6))
    q2 = float(params.get("charge2_C", 1e-6))
    r_min = float(params.get("distance_min_m", 0.01))
    r_max = float(params.get("distance_max_m", 1.0))
    k = 8.9875517923e9
    n = 60
    points = []
    for i in range(n):
        r = r_min + (r_max - r_min) * i / (n - 1)
        f = k * q1 * q2 / (r * r)
        points.append({"distance_m": r, "force_N": f})
    return points, _series_meta("距离 (m)", [{"key": "force_N", "label": "库仑力 (N)", "unit": "N"}])


def adapter_electric_field_point(params: dict):
    """点电荷电场：E=kQ/r²，扫描距离。"""
    q = float(params.get("charge_C", 1e-6))
    r_min = float(params.get("distance_min_m", 0.01))
    r_max = float(params.get("distance_max_m", 2.0))
    k = 8.9875517923e9
    n = 60
    points = []
    for i in range(n):
        r = r_min + (r_max - r_min) * i / (n - 1)
        e = k * q / (r * r)
        points.append({"distance_m": r, "field_V_m": e})
    return points, _series_meta("距离 (m)", [{"key": "field_V_m", "label": "电场强度 (V/m)", "unit": "V/m"}])


def adapter_electric_potential(params: dict):
    """点电荷电势：V=kQ/r，扫描距离。"""
    q = float(params.get("charge_C", 1e-6))
    r_min = float(params.get("distance_min_m", 0.05))
    r_max = float(params.get("distance_max_m", 5.0))
    k = 8.9875517923e9
    n = 60
    points = []
    for i in range(n):
        r = r_min + (r_max - r_min) * i / (n - 1)
        v = k * q / r
        points.append({"distance_m": r, "potential_V": v})
    return points, _series_meta("距离 (m)", [{"key": "potential_V", "label": "电势 (V)", "unit": "V"}])


def adapter_parallel_plate_capacitor(params: dict):
    """平行板电容：C=ε0εr·A/d，扫描板间距。"""
    area = float(params.get("area_m2", 0.01))
    epsilon_r = float(params.get("relative_permittivity", 1.0))
    d_min = float(params.get("gap_min_m", 0.0001))
    d_max = float(params.get("gap_max_m", 0.01))
    eps0 = 8.8541878128e-12
    n = 60
    points = []
    for i in range(n):
        d = d_min + (d_max - d_min) * i / (n - 1)
        c = eps0 * epsilon_r * area / d
        points.append({"gap_m": d, "capacitance_F": c})
    return points, _series_meta("板间距 (m)", [{"key": "capacitance_F", "label": "电容 (F)", "unit": "F"}])


def adapter_capacitor_energy(params: dict):
    """电容储能：U=½CV²，扫描电压。"""
    capacitance = float(params.get("capacitance_F", 1e-6))
    v_max = float(params.get("voltage_max_V", 100.0))
    n = 60
    points = []
    for i in range(n):
        v = v_max * i / (n - 1)
        u = 0.5 * capacitance * v * v
        points.append({"voltage_V": v, "energy_J": u})
    return points, _series_meta("电压 (V)", [{"key": "energy_J", "label": "储存能量 (J)", "unit": "J"}])


def adapter_resistivity_ohm(params: dict):
    """电阻定律：R=ρL/A，扫描导体长度。"""
    rho = float(params.get("resistivity", 1.68e-8))
    area = float(params.get("cross_area_m2", 1e-6))
    l_max = float(params.get("length_max_m", 100.0))
    n = 60
    points = []
    for i in range(n):
        l = l_max * i / (n - 1)
        r = rho * l / area
        points.append({"length_m": l, "resistance_ohm": r})
    return points, _series_meta("长度 (m)", [{"key": "resistance_ohm", "label": "电阻 (Ω)", "unit": "Ω"}])


def adapter_lorentz_force(params: dict):
    """洛伦兹力：F=qvB·sinθ，扫描角度。"""
    q = float(params.get("charge_C", 1.6e-19))
    v = float(params.get("velocity_m_s", 1e6))
    b = float(params.get("magnetic_field_T", 0.5))
    n = 60
    points = []
    for i in range(n):
        theta = math.pi * i / (n - 1)
        f = abs(q * v * b * math.sin(theta))
        points.append({"angle_deg": math.degrees(theta), "force_N": f})
    return points, _series_meta("角度 θ (度)", [{"key": "force_N", "label": "洛伦兹力 (N)", "unit": "N"}])


def adapter_biot_savart(params: dict):
    """毕奥-萨伐尔定律（长直导线）：B=μ0I/(2πr)，扫描距离。"""
    current = float(params.get("current_A", 10.0))
    r_min = float(params.get("distance_min_m", 0.01))
    r_max = float(params.get("distance_max_m", 1.0))
    mu0 = 4.0 * math.pi * 1e-7
    n = 60
    points = []
    for i in range(n):
        r = r_min + (r_max - r_min) * i / (n - 1)
        b = mu0 * current / (2.0 * math.pi * r)
        points.append({"distance_m": r, "field_T": b})
    return points, _series_meta("距离 (m)", [{"key": "field_T", "label": "磁感应强度 (T)", "unit": "T"}])


def adapter_solenoid_field(params: dict):
    """螺线管磁场：B=μ0nI，扫描电流。"""
    turns_per_m = float(params.get("turns_per_meter", 1000.0))
    i_max = float(params.get("current_max_A", 10.0))
    mu0 = 4.0 * math.pi * 1e-7
    n = 50
    points = []
    for i in range(n):
        current = i_max * i / (n - 1)
        b = mu0 * turns_per_m * current
        points.append({"current_A": current, "field_T": b})
    return points, _series_meta("电流 (A)", [{"key": "field_T", "label": "磁感应强度 (T)", "unit": "T"}])


def adapter_faraday_induction(params: dict):
    """法拉第电磁感应（交流发电机）：EMF=NBAω·sin(ωt)，时间演化。"""
    turns = float(params.get("turns", 100.0))
    b = float(params.get("magnetic_field_T", 0.5))
    area = float(params.get("loop_area_m2", 0.01))
    omega = float(params.get("angular_velocity", 50.0))
    seconds = float(params.get("seconds", 0.5))
    n = 80
    points = []
    for i in range(n):
        t = seconds * i / (n - 1)
        emf = turns * b * area * omega * math.sin(omega * t)
        points.append({"t_s": t, "emf_V": emf})
    return points, _series_meta("时间 (s)", [{"key": "emf_V", "label": "感应电动势 (V)", "unit": "V"}])


def adapter_skin_effect(params: dict):
    """趋肤效应：δ=1/√(πfμσ)，扫描频率。"""
    conductivity = float(params.get("conductivity", 5.8e7))
    mu = 4.0 * math.pi * 1e-7
    f_min = float(params.get("freq_min_hz", 1000.0))
    f_max = float(params.get("freq_max_hz", 1e8))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        f = f_min * (f_max / f_min) ** ratio
        delta = 1.0 / math.sqrt(math.pi * f * mu * conductivity)
        points.append({"freq_hz": f, "skin_depth_m": delta})
    return points, _series_meta("频率 (Hz)", [{"key": "skin_depth_m", "label": "趋肤深度 (m)", "unit": "m"}])


def adapter_wave_impedance(params: dict):
    """波阻抗：η=√(μ/ε)=377/√εr Ω，扫描相对介电常数。"""
    eps_min = float(params.get("epsilon_min", 1.0))
    eps_max = float(params.get("epsilon_max", 80.0))
    n = 50
    points = []
    for i in range(n):
        eps = eps_min + (eps_max - eps_min) * i / (n - 1)
        eta = 377.0 / math.sqrt(eps)
        points.append({"relative_permittivity": eps, "impedance_ohm": eta})
    return points, _series_meta("相对介电常数 εr", [{"key": "impedance_ohm", "label": "波阻抗 (Ω)", "unit": "Ω"}])


def adapter_transmission_wavelength(params: dict):
    """电磁波波长：λ=c/f，扫描频率。"""
    f_min = float(params.get("freq_min_mhz", 1.0))
    f_max = float(params.get("freq_max_mhz", 10000.0))
    c = 299792458.0
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        f_mhz = f_min * (f_max / f_min) ** ratio
        wavelength = c / (f_mhz * 1e6)
        points.append({"freq_mhz": f_mhz, "wavelength_m": wavelength})
    return points, _series_meta("频率 (MHz)", [{"key": "wavelength_m", "label": "波长 (m)", "unit": "m"}])


def adapter_magnetic_dipole(params: dict):
    """磁偶极子轴线上磁场：B=μ0m/(2πr³)，扫描距离。"""
    moment = float(params.get("magnetic_moment", 1.0))
    r_min = float(params.get("distance_min_m", 0.1))
    r_max = float(params.get("distance_max_m", 2.0))
    mu0 = 4.0 * math.pi * 1e-7
    n = 60
    points = []
    for i in range(n):
        r = r_min + (r_max - r_min) * i / (n - 1)
        b = mu0 * moment / (2.0 * math.pi * r ** 3)
        points.append({"distance_m": r, "field_T": b})
    return points, _series_meta("距离 (m)", [{"key": "field_T", "label": "磁感应强度 (T)", "unit": "T"}])


def adapter_hall_effect(params: dict):
    """霍尔效应：VH=IB/(nqd)，扫描磁场。"""
    current = float(params.get("current_A", 1.0))
    carrier_density = float(params.get("carrier_density", 8.5e28))
    thickness = float(params.get("thickness_m", 1e-3))
    b_max = float(params.get("b_max_T", 2.0))
    q = 1.602176634e-19
    n = 60
    points = []
    for i in range(n):
        b = b_max * i / (n - 1)
        vh = current * b / (carrier_density * q * thickness)
        points.append({"magnetic_field_T": b, "hall_voltage_V": vh})
    return points, _series_meta("磁场 (T)", [{"key": "hall_voltage_V", "label": "霍尔电压 (V)", "unit": "V"}])


# ---------------------------------------------------------------- 第十轮扩充：光学

def adapter_snell_law(params: dict):
    """斯涅尔折射定律：θ2=asin(n1·sinθ1/n2)，扫描入射角。"""
    n1 = float(params.get("n1", 1.0))
    n2 = float(params.get("n2", 1.5))
    n = 60
    points = []
    for i in range(n):
        theta1 = (math.pi / 2.0 - 0.02) * i / (n - 1)
        sin2 = n1 * math.sin(theta1) / n2
        theta2 = math.asin(min(1.0, max(-1.0, sin2)))
        points.append({"incident_angle_deg": math.degrees(theta1), "refracted_angle_deg": math.degrees(theta2)})
    return points, _series_meta("入射角 (度)", [{"key": "refracted_angle_deg", "label": "折射角 (度)", "unit": "度"}])


def adapter_critical_angle(params: dict):
    """全反射临界角：θc=asin(n2/n1)，扫描折射率比。"""
    n1 = float(params.get("n1", 1.5))
    ratio_min = float(params.get("ratio_min", 0.2))
    ratio_max = float(params.get("ratio_max", 0.95))
    n = 60
    points = []
    for i in range(n):
        ratio = ratio_min + (ratio_max - ratio_min) * i / (n - 1)
        theta_c = math.asin(ratio)
        points.append({"ratio": ratio, "critical_angle_deg": math.degrees(theta_c)})
    return points, _series_meta("折射率比 n2/n1", [{"key": "critical_angle_deg", "label": "临界角 (度)", "unit": "度"}])


def adapter_lens_equation(params: dict):
    """薄透镜方程：1/f=1/u+1/v，扫描物距。"""
    focal = float(params.get("focal_length_cm", 10.0))
    u_min = float(params.get("object_dist_min_cm", 2.0))
    u_max = float(params.get("object_dist_max_cm", 100.0))
    n = 80
    points = []
    for i in range(n):
        u = u_min + (u_max - u_min) * i / (n - 1)
        v = u * focal / (u - focal) if abs(u - focal) > 0.01 else 0.0
        points.append({"object_distance_cm": u, "image_distance_cm": v})
    return points, _series_meta("物距 (cm)", [{"key": "image_distance_cm", "label": "像距 (cm)", "unit": "cm"}])


def adapter_magnification(params: dict):
    """透镜放大率：m=-v/u，扫描物距。"""
    focal = float(params.get("focal_length_cm", 10.0))
    u_min = float(params.get("object_dist_min_cm", 5.0))
    u_max = float(params.get("object_dist_max_cm", 100.0))
    n = 80
    points = []
    for i in range(n):
        u = u_min + (u_max - u_min) * i / (n - 1)
        v = u * focal / (u - focal) if abs(u - focal) > 0.01 else 0.0
        m = -v / u if u > 0 else 0.0
        points.append({"object_distance_cm": u, "magnification": m})
    return points, _series_meta("物距 (cm)", [{"key": "magnification", "label": "放大率 m", "unit": "倍"}])


def adapter_thin_film_interference(params: dict):
    """薄膜干涉反射率：R 随膜厚变化。"""
    n_film = float(params.get("film_index", 1.38))
    wavelength_nm = float(params.get("wavelength_nm", 550.0))
    thickness_max = float(params.get("thickness_max_nm", 800.0))
    n = 80
    points = []
    for i in range(n):
        d = thickness_max * i / (n - 1)
        r12 = (1.0 - n_film) / (1.0 + n_film)
        delta = 4.0 * math.pi * n_film * d / wavelength_nm
        r = (2.0 * r12 * r12 * (1.0 - math.cos(delta))) / (1.0 + r12 ** 4 - 2.0 * r12 * r12 * math.cos(delta))
        points.append({"thickness_nm": d, "reflectance": r})
    return points, _series_meta("膜厚 (nm)", [{"key": "reflectance", "label": "反射率 R", "unit": "1"}])


def adapter_single_slit_diffraction(params: dict):
    """单缝衍射：I=I0·sinc²(β)，扫描角度。"""
    slit_width = float(params.get("slit_width_um", 5.0))
    wavelength_nm = float(params.get("wavelength_nm", 550.0))
    angle_max = float(params.get("angle_max_deg", 20.0))
    n = 100
    points = []
    for i in range(n):
        theta = math.radians(-angle_max + 2.0 * angle_max * i / (n - 1))
        beta = math.pi * slit_width * 1e-6 * math.sin(theta) / (wavelength_nm * 1e-9)
        intensity = (math.sin(beta) / beta) ** 2 if abs(beta) > 1e-9 else 1.0
        points.append({"angle_deg": math.degrees(theta), "intensity": intensity})
    return points, _series_meta("角度 (度)", [{"key": "intensity", "label": "相对光强 I/I0", "unit": "1"}])


def adapter_diffraction_grating(params: dict):
    """衍射光栅：N 缝干涉，扫描角度。"""
    n_slits = int(params.get("n_slits", 10))
    d_um = float(params.get("spacing_um", 2.0))
    wavelength_nm = float(params.get("wavelength_nm", 550.0))
    angle_max = float(params.get("angle_max_deg", 30.0))
    n = 200
    points = []
    for i in range(n):
        theta = math.radians(-angle_max + 2.0 * angle_max * i / (n - 1))
        beta = math.pi * d_um * 1e-6 * math.sin(theta) / (wavelength_nm * 1e-9)
        gamma = beta
        single = (math.sin(beta) / beta) ** 2 if abs(beta) > 1e-9 else 1.0
        inter = (math.sin(n_slits * gamma) / math.sin(gamma)) ** 2 if abs(math.sin(gamma)) > 1e-9 else float(n_slits * n_slits)
        points.append({"angle_deg": math.degrees(theta), "intensity": single * inter})
    return points, _series_meta("角度 (度)", [{"key": "intensity", "label": "相对光强", "unit": "1"}])


def adapter_young_double_slit(params: dict):
    """杨氏双缝干涉：I=I0·cos²(δ/2)，扫描位置。"""
    slit_sep = float(params.get("slit_separation_mm", 0.5))
    wavelength_nm = float(params.get("wavelength_nm", 550.0))
    screen_dist = float(params.get("screen_distance_m", 1.0))
    x_max = float(params.get("position_max_cm", 3.0))
    n = 120
    points = []
    for i in range(n):
        x = -x_max + 2.0 * x_max * i / (n - 1)
        delta = 2.0 * math.pi * slit_sep * 1e-3 * (x * 1e-2) / (wavelength_nm * 1e-9 * screen_dist)
        points.append({"position_cm": x, "intensity": math.cos(delta / 2.0) ** 2})
    return points, _series_meta("屏上位置 (cm)", [{"key": "intensity", "label": "相对光强", "unit": "1"}])


def adapter_brewster_angle(params: dict):
    """布儒斯特角：θB=atan(n2/n1)，扫描介质折射率。"""
    n1 = float(params.get("n1", 1.0))
    n2_min = float(params.get("n2_min", 1.0))
    n2_max = float(params.get("n2_max", 3.0))
    n = 60
    points = []
    for i in range(n):
        n2 = n2_min + (n2_max - n2_min) * i / (n - 1)
        theta_b = math.atan(n2 / n1)
        points.append({"n2": n2, "brewster_angle_deg": math.degrees(theta_b)})
    return points, _series_meta("介质折射率 n2", [{"key": "brewster_angle_deg", "label": "布儒斯特角 (度)", "unit": "度"}])


def adapter_fresnel_reflectance(params: dict):
    """菲涅尔反射率：s/p 偏振随入射角变化。"""
    n1 = float(params.get("n1", 1.0))
    n2 = float(params.get("n2", 1.5))
    n = 90
    points = []
    for i in range(n):
        theta_i = (math.pi / 2.0 - 0.01) * i / (n - 1)
        sin_t = n1 * math.sin(theta_i) / n2
        if sin_t > 1.0:
            rs = rp = 1.0
        else:
            theta_t = math.asin(sin_t)
            rs = ((n1 * math.cos(theta_i) - n2 * math.cos(theta_t)) / (n1 * math.cos(theta_i) + n2 * math.cos(theta_t))) ** 2
            rp = ((n1 * math.cos(theta_t) - n2 * math.cos(theta_i)) / (n1 * math.cos(theta_t) + n2 * math.cos(theta_i))) ** 2
        points.append({"angle_deg": math.degrees(theta_i), "s_polarized": rs, "p_polarized": rp})
    return points, _series_meta("入射角 (度)", [
        {"key": "s_polarized", "label": "s 偏振反射率", "unit": "1"},
        {"key": "p_polarized", "label": "p 偏振反射率", "unit": "1"},
    ])


def adapter_optical_fiber_na(params: dict):
    """光纤数值孔径：NA=√(n1²-n2²)，扫描包层折射率。"""
    n_core = float(params.get("core_index", 1.5))
    n2_min = float(params.get("cladding_min", 1.0))
    n2_max = float(params.get("cladding_max", 1.49))
    n = 60
    points = []
    for i in range(n):
        n2 = n2_min + (n2_max - n2_min) * i / (n - 1)
        na = math.sqrt(max(0.0, n_core ** 2 - n2 ** 2))
        points.append({"cladding_index": n2, "numerical_aperture": na, "acceptance_angle_deg": math.degrees(math.asin(min(1.0, na)))})
    return points, _series_meta("包层折射率 n2", [
        {"key": "numerical_aperture", "label": "数值孔径 NA", "unit": "1"},
        {"key": "acceptance_angle_deg", "label": "接收角 (度)", "unit": "度"},
    ])


def adapter_doppler_shift_light(params: dict):
    """光的多普勒效应：λ'=λ√((1+β)/(1-β))，扫描速度。"""
    wavelength_nm = float(params.get("wavelength_nm", 550.0))
    v_max = float(params.get("velocity_max_km_s", 100000.0))
    c = 299792.458
    n = 60
    points = []
    for i in range(n):
        v = -v_max + 2.0 * v_max * i / (n - 1)
        beta = v / c
        lam = wavelength_nm * math.sqrt((1.0 + beta) / (1.0 - beta))
        points.append({"velocity_km_s": v, "shifted_wavelength_nm": lam})
    return points, _series_meta("速度 (km/s)", [{"key": "shifted_wavelength_nm", "label": "观测波长 (nm)", "unit": "nm"}])


def adapter_planck_curve(params: dict):
    """普朗克黑体辐射：B(λ,T)，扫描波长。"""
    temp_k = float(params.get("temperature_K", 5800.0))
    lam_min = float(params.get("wavelength_min_nm", 100.0))
    lam_max = float(params.get("wavelength_max_nm", 3000.0))
    h = 6.62607015e-34
    c = 299792458.0
    kb = 1.380649e-23
    n = 100
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        lam = lam_min * (lam_max / lam_min) ** ratio
        lam_m = lam * 1e-9
        exp_arg = h * c / (lam_m * kb * temp_k)
        if exp_arg > 700.0:
            b_lam = 0.0
        else:
            b_lam = 2.0 * h * c * c / (lam_m ** 5) / (math.exp(exp_arg) - 1.0)
        points.append({"wavelength_nm": lam, "spectral_radiance": b_lam})
    return points, _series_meta("波长 (nm)", [{"key": "spectral_radiance", "label": "光谱辐亮度", "unit": "W/(m²·sr·m)"}])


def adapter_rayleigh_scattering(params: dict):
    """瑞利散射：I∝1/λ⁴，扫描波长。"""
    lam_min = float(params.get("wavelength_min_nm", 380.0))
    lam_max = float(params.get("wavelength_max_nm", 750.0))
    n = 60
    points = []
    for i in range(n):
        lam = lam_min + (lam_max - lam_min) * i / (n - 1)
        intensity = 1.0 / (lam ** 4)
        points.append({"wavelength_nm": lam, "relative_intensity": intensity / (1.0 / (lam_min ** 4))})
    return points, _series_meta("波长 (nm)", [{"key": "relative_intensity", "label": "相对散射强度", "unit": "1"}])


def adapter_fabry_perot(params: dict):
    """法布里-珀罗干涉仪：T=1/(1+F·sin²(δ/2))，扫描相位。"""
    finesse_coeff = float(params.get("finesse_coefficient", 30.0))
    n = 120
    points = []
    for i in range(n):
        delta = 2.0 * math.pi * i / (n - 1)
        t = 1.0 / (1.0 + finesse_coeff * math.sin(delta / 2.0) ** 2)
        points.append({"phase": delta, "transmission": t})
    return points, _series_meta("相位 δ (rad)", [{"key": "transmission", "label": "透过率 T", "unit": "1"}])


# ---------------------------------------------------------------- 第十一轮扩充：声学

def adapter_sound_speed(params: dict):
    """声速：c=√(γRT/M)，扫描温度。"""
    gamma = float(params.get("gamma_ratio", 1.4))
    molar_mass = float(params.get("molar_mass", 0.029))
    t_min = float(params.get("temp_min_C", -30.0))
    t_max = float(params.get("temp_max_C", 100.0))
    r = 8.31446261815324
    n = 60
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        c = math.sqrt(gamma * r * (t + 273.15) / molar_mass)
        points.append({"temp_C": t, "speed_m_s": c})
    return points, _series_meta("温度 (°C)", [{"key": "speed_m_s", "label": "声速 (m/s)", "unit": "m/s"}])


def adapter_doppler_effect(params: dict):
    """多普勒效应：f'=f·c/(c-v)，扫描声源速度。"""
    freq = float(params.get("source_freq_hz", 1000.0))
    v_min = float(params.get("velocity_min_m_s", -50.0))
    v_max = float(params.get("velocity_max_m_s", 50.0))
    c = 343.0
    n = 60
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        f_obs = freq * c / (c - v)
        points.append({"velocity_m_s": v, "observed_freq_hz": f_obs})
    return points, _series_meta("声源速度 (m/s)", [{"key": "observed_freq_hz", "label": "观测频率 (Hz)", "unit": "Hz"}])


def adapter_sound_pressure_level(params: dict):
    """声压级随距离衰减：Lp=Lw-20log10(r)-11，扫描距离。"""
    power_level = float(params.get("sound_power_level_db", 100.0))
    r_min = float(params.get("distance_min_m", 1.0))
    r_max = float(params.get("distance_max_m", 100.0))
    n = 60
    points = []
    for i in range(n):
        r = r_min + (r_max - r_min) * i / (n - 1)
        lp = power_level - 20.0 * math.log10(r) - 11.0
        points.append({"distance_m": r, "spl_db": lp})
    return points, _series_meta("距离 (m)", [{"key": "spl_db", "label": "声压级 (dB)", "unit": "dB"}])


def adapter_standing_wave_tube(params: dict):
    """两端开口管共振：fn=n·c/(2L)，扫描谐波阶数。"""
    length = float(params.get("length_m", 1.0))
    speed = float(params.get("speed_m_s", 343.0))
    n_max = int(params.get("harmonic_max", 10))
    points = []
    for n in range(1, n_max + 1):
        f = n * speed / (2.0 * length)
        points.append({"harmonic": n, "frequency_hz": f})
    return points, _series_meta("谐波阶数 n", [{"key": "frequency_hz", "label": "共振频率 (Hz)", "unit": "Hz"}])


def adapter_organ_pipe(params: dict):
    """一端闭管共振：fn=(2n-1)c/(4L)，扫描谐波阶数。"""
    length = float(params.get("length_m", 1.0))
    speed = float(params.get("speed_m_s", 343.0))
    n_max = int(params.get("harmonic_max", 10))
    points = []
    for n in range(1, n_max + 1):
        f = (2 * n - 1) * speed / (4.0 * length)
        points.append({"harmonic": n, "frequency_hz": f})
    return points, _series_meta("谐波阶数 n", [{"key": "frequency_hz", "label": "共振频率 (Hz)", "unit": "Hz"}])


def adapter_string_frequency(params: dict):
    """弦振动频率：f=(1/2L)√(T/μ)，扫描弦长。"""
    tension = float(params.get("tension_N", 100.0))
    linear_density = float(params.get("linear_density", 0.001))
    l_min = float(params.get("length_min_m", 0.1))
    l_max = float(params.get("length_max_m", 1.0))
    n = 60
    points = []
    for i in range(n):
        l = l_min + (l_max - l_min) * i / (n - 1)
        f = math.sqrt(tension / linear_density) / (2.0 * l)
        points.append({"length_m": l, "frequency_hz": f})
    return points, _series_meta("弦长 (m)", [{"key": "frequency_hz", "label": "振动频率 (Hz)", "unit": "Hz"}])


def adapter_wave_intensity(params: dict):
    """点声源声强：I=P/(4πr²)，扫描距离。"""
    power = float(params.get("power_W", 1.0))
    r_min = float(params.get("distance_min_m", 0.5))
    r_max = float(params.get("distance_max_m", 20.0))
    n = 60
    points = []
    for i in range(n):
        r = r_min + (r_max - r_min) * i / (n - 1)
        intensity = power / (4.0 * math.pi * r * r)
        points.append({"distance_m": r, "intensity_W_m2": intensity})
    return points, _series_meta("距离 (m)", [{"key": "intensity_W_m2", "label": "声强 (W/m²)", "unit": "W/m²"}])


def adapter_acoustic_impedance(params: dict):
    """声阻抗：Z=ρc，扫描介质密度。"""
    rho_min = float(params.get("density_min", 1.0))
    rho_max = float(params.get("density_max", 1500.0))
    speed = float(params.get("speed_m_s", 1500.0))
    n = 60
    points = []
    for i in range(n):
        rho = rho_min + (rho_max - rho_min) * i / (n - 1)
        z = rho * speed
        points.append({"density": rho, "impedance": z})
    return points, _series_meta("介质密度 (kg/m³)", [{"key": "impedance", "label": "声阻抗 (Pa·s/m)", "unit": "Pa·s/m"}])


def adapter_reverberation_time(params: dict):
    """混响时间（赛宾公式）：RT60=0.161V/A，扫描吸声面积。"""
    volume = float(params.get("room_volume_m3", 200.0))
    absorption = float(params.get("absorption_coefficient", 0.2))
    area_min = float(params.get("area_min_m2", 50.0))
    area_max = float(params.get("area_max_m2", 1000.0))
    n = 60
    points = []
    for i in range(n):
        area = area_min + (area_max - area_min) * i / (n - 1)
        a_total = absorption * area
        rt = 0.161 * volume / a_total if a_total > 0 else 0.0
        points.append({"area_m2": area, "reverberation_s": rt})
    return points, _series_meta("吸声面积 (m²)", [{"key": "reverberation_s", "label": "混响时间 RT60 (s)", "unit": "s"}])


def adapter_helmholtz_resonator(params: dict):
    """亥姆霍兹共振器：f=(c/2π)√(S/(V·L))，扫描颈口面积。"""
    speed = float(params.get("speed_m_s", 343.0))
    volume = float(params.get("cavity_volume_m3", 0.001))
    neck_length = float(params.get("neck_length_m", 0.05))
    s_min = float(params.get("neck_area_min_m2", 1e-5))
    s_max = float(params.get("neck_area_max_m2", 1e-3))
    n = 60
    points = []
    for i in range(n):
        s = s_min + (s_max - s_min) * i / (n - 1)
        f = speed / (2.0 * math.pi) * math.sqrt(s / (volume * neck_length))
        points.append({"neck_area_m2": s, "frequency_hz": f})
    return points, _series_meta("颈口面积 (m²)", [{"key": "frequency_hz", "label": "共振频率 (Hz)", "unit": "Hz"}])


def adapter_beat_frequency(params: dict):
    """拍频：两列频率相近的波叠加，时间波形。"""
    f1 = float(params.get("freq1_hz", 100.0))
    f2 = float(params.get("freq2_hz", 105.0))
    seconds = float(params.get("seconds", 0.5))
    n = 150
    points = []
    for i in range(n):
        t = seconds * i / (n - 1)
        y = math.sin(2.0 * math.pi * f1 * t) + math.sin(2.0 * math.pi * f2 * t)
        points.append({"t_s": t, "amplitude": y})
    return points, _series_meta("时间 (s)", [{"key": "amplitude", "label": "合成振幅", "unit": "1"}])


def adapter_decibel_addition(params: dict):
    """分贝叠加：n 个相同声源 L= L1+10lg(n)，扫描声源数。"""
    single_db = float(params.get("single_source_db", 80.0))
    n_max = int(params.get("source_max", 20))
    points = []
    for n in range(1, n_max + 1):
        total = single_db + 10.0 * math.log10(n)
        points.append({"sources": n, "total_db": total})
    return points, _series_meta("声源数量 n", [{"key": "total_db", "label": "总声级 (dB)", "unit": "dB"}])


def adapter_threshold_of_hearing(params: dict):
    """听阈曲线（简化）：人耳听阈随频率变化。"""
    f_min = float(params.get("freq_min_hz", 20.0))
    f_max = float(params.get("freq_max_hz", 20000.0))
    n = 80
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        f = f_min * (f_max / f_min) ** ratio
        logf = math.log10(f)
        threshold = 3.64 * (logf - 3.3) ** 2 + 20.0 - 10.0 * math.exp(-((logf - 3.3) ** 2) / 0.8)
        threshold = max(-10.0, min(threshold, 120.0))
        points.append({"freq_hz": f, "threshold_db": threshold})
    return points, _series_meta("频率 (Hz)", [{"key": "threshold_db", "label": "听阈声压级 (dB)", "unit": "dB"}])


def adapter_air_attenuation(params: dict):
    """空气声衰减（ISO 9613 近似）：衰减系数随频率变化。"""
    humidity = float(params.get("humidity_percent", 50.0))
    f_min = float(params.get("freq_min_hz", 100.0))
    f_max = float(params.get("freq_max_hz", 10000.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        f = f_min * (f_max / f_min) ** ratio
        alpha = 0.0001 * (f ** 1.5) / (1.0 + 0.02 * humidity) + 0.011 * (f / 1000.0) ** 2
        points.append({"freq_hz": f, "attenuation_db_m": alpha})
    return points, _series_meta("频率 (Hz)", [{"key": "attenuation_db_m", "label": "衰减系数 (dB/m)", "unit": "dB/m"}])


def adapter_sonar_echo(params: dict):
    """声呐测距：d=c·t/2，扫描回波时间。"""
    speed = float(params.get("speed_m_s", 1500.0))
    t_max = float(params.get("time_max_s", 2.0))
    n = 60
    points = []
    for i in range(n):
        t = t_max * i / (n - 1)
        d = speed * t / 2.0
        points.append({"echo_time_s": t, "distance_m": d})
    return points, _series_meta("回波时间 (s)", [{"key": "distance_m", "label": "目标距离 (m)", "unit": "m"}])


# ---------------------------------------------------------------- 第十二轮扩充：结构力学

def adapter_hooke_law(params: dict):
    """胡克定律：σ=Eε，扫描应变。"""
    modulus = float(params.get("youngs_modulus_GPa", 200.0))
    strain_max = float(params.get("strain_max", 0.005))
    n = 60
    points = []
    for i in range(n):
        eps = strain_max * i / (n - 1)
        sigma = modulus * 1e9 * eps
        points.append({"strain": eps, "stress_MPa": sigma / 1e6})
    return points, _series_meta("应变 ε", [{"key": "stress_MPa", "label": "应力 (MPa)", "unit": "MPa"}])


def adapter_axial_deformation(params: dict):
    """轴向拉压变形：δ=PL/(AE)，扫描载荷。"""
    length = float(params.get("length_m", 2.0))
    area = float(params.get("area_m2", 1e-4))
    modulus = float(params.get("youngs_modulus_GPa", 200.0))
    load_max = float(params.get("load_max_kN", 100.0))
    n = 60
    points = []
    for i in range(n):
        p = load_max * 1000.0 * i / (n - 1)
        delta = p * length / (area * modulus * 1e9)
        points.append({"load_kN": p / 1000.0, "deformation_mm": delta * 1000.0})
    return points, _series_meta("载荷 (kN)", [{"key": "deformation_mm", "label": "变形量 (mm)", "unit": "mm"}])


def adapter_beam_bending(params: dict):
    """简支梁跨中挠度：δ=PL³/(48EI)，扫描载荷。"""
    length = float(params.get("length_m", 4.0))
    inertia = float(params.get("inertia_m4", 1e-5))
    modulus = float(params.get("youngs_modulus_GPa", 200.0))
    load_max = float(params.get("load_max_kN", 50.0))
    n = 60
    points = []
    for i in range(n):
        p = load_max * 1000.0 * i / (n - 1)
        delta = p * length ** 3 / (48.0 * modulus * 1e9 * inertia)
        points.append({"load_kN": p / 1000.0, "deflection_mm": delta * 1000.0})
    return points, _series_meta("载荷 (kN)", [{"key": "deflection_mm", "label": "跨中挠度 (mm)", "unit": "mm"}])


def adapter_cantilever_deflection(params: dict):
    """悬臂梁均布载荷挠度：δ=qL⁴/(8EI)，扫描梁长。"""
    load_q = float(params.get("distributed_load_N_m", 1000.0))
    inertia = float(params.get("inertia_m4", 1e-5))
    modulus = float(params.get("youngs_modulus_GPa", 200.0))
    l_max = float(params.get("length_max_m", 5.0))
    n = 60
    points = []
    for i in range(n):
        l = 0.5 + (l_max - 0.5) * i / (n - 1)
        delta = load_q * l ** 4 / (8.0 * modulus * 1e9 * inertia)
        points.append({"length_m": l, "deflection_mm": delta * 1000.0})
    return points, _series_meta("梁长 (m)", [{"key": "deflection_mm", "label": "端部挠度 (mm)", "unit": "mm"}])


def adapter_buckling_euler(params: dict):
    """欧拉压杆临界载荷：Pcr=π²EI/(KL)²，扫描杆长。"""
    inertia = float(params.get("inertia_m4", 1e-6))
    modulus = float(params.get("youngs_modulus_GPa", 200.0))
    k_factor = float(params.get("k_factor", 1.0))
    l_max = float(params.get("length_max_m", 5.0))
    n = 60
    points = []
    for i in range(n):
        l = 0.3 + (l_max - 0.3) * i / (n - 1)
        pcr = math.pi ** 2 * modulus * 1e9 * inertia / ((k_factor * l) ** 2)
        points.append({"length_m": l, "critical_load_kN": pcr / 1000.0})
    return points, _series_meta("杆长 (m)", [{"key": "critical_load_kN", "label": "临界载荷 (kN)", "unit": "kN"}])


def adapter_shear_stress(params: dict):
    """平均剪应力：τ=V/A，扫描剪力。"""
    area = float(params.get("area_m2", 1e-3))
    shear_max = float(params.get("shear_max_kN", 100.0))
    n = 60
    points = []
    for i in range(n):
        v = shear_max * 1000.0 * i / (n - 1)
        tau = v / area
        points.append({"shear_force_kN": v / 1000.0, "shear_stress_MPa": tau / 1e6})
    return points, _series_meta("剪力 (kN)", [{"key": "shear_stress_MPa", "label": "剪应力 (MPa)", "unit": "MPa"}])


def adapter_torsion_shaft(params: dict):
    """圆轴扭转角：θ=TL/(GJ)，扫描扭矩。"""
    length = float(params.get("length_m", 1.0))
    polar_inertia = float(params.get("polar_inertia_m4", 1e-6))
    shear_modulus = float(params.get("shear_modulus_GPa", 80.0))
    torque_max = float(params.get("torque_max_kNm", 20.0))
    n = 60
    points = []
    for i in range(n):
        t = torque_max * 1000.0 * i / (n - 1)
        theta = t * length / (shear_modulus * 1e9 * polar_inertia)
        points.append({"torque_kNm": t / 1000.0, "twist_angle_deg": math.degrees(theta)})
    return points, _series_meta("扭矩 (kN·m)", [{"key": "twist_angle_deg", "label": "扭转角 (度)", "unit": "度"}])


def adapter_bending_stress(params: dict):
    """弯曲正应力：σ=My/I，扫描弯矩。"""
    distance = float(params.get("distance_to_neutral_m", 0.05))
    inertia = float(params.get("inertia_m4", 1e-5))
    moment_max = float(params.get("moment_max_kNm", 100.0))
    n = 60
    points = []
    for i in range(n):
        m = moment_max * 1000.0 * i / (n - 1)
        sigma = m * distance / inertia
        points.append({"moment_kNm": m / 1000.0, "bending_stress_MPa": sigma / 1e6})
    return points, _series_meta("弯矩 (kN·m)", [{"key": "bending_stress_MPa", "label": "弯曲应力 (MPa)", "unit": "MPa"}])


def adapter_mohr_circle(params: dict):
    """莫尔圆：斜截面正应力随角度变化。"""
    sigma_x = float(params.get("sigma_x_MPa", 80.0))
    sigma_y = float(params.get("sigma_y_MPa", 20.0))
    tau_xy = float(params.get("tau_xy_MPa", 30.0))
    n = 90
    points = []
    for i in range(n):
        theta = math.pi * i / (n - 1)
        sigma_theta = (sigma_x + sigma_y) / 2.0 + (sigma_x - sigma_y) / 2.0 * math.cos(2.0 * theta) + tau_xy * math.sin(2.0 * theta)
        tau_theta = -(sigma_x - sigma_y) / 2.0 * math.sin(2.0 * theta) + tau_xy * math.cos(2.0 * theta)
        points.append({"angle_deg": math.degrees(theta), "sigma_MPa": sigma_theta, "tau_MPa": tau_theta})
    return points, _series_meta("截面角度 (度)", [
        {"key": "sigma_MPa", "label": "正应力 σ (MPa)", "unit": "MPa"},
        {"key": "tau_MPa", "label": "剪应力 τ (MPa)", "unit": "MPa"},
    ])


def adapter_pressure_vessel(params: dict):
    """薄壁压力容器：σ=pr/t，扫描内压。"""
    radius = float(params.get("radius_m", 0.5))
    thickness = float(params.get("thickness_m", 0.01))
    p_max = float(params.get("pressure_max_MPa", 5.0))
    n = 60
    points = []
    for i in range(n):
        p = p_max * 1e6 * i / (n - 1)
        sigma_hoop = p * radius / thickness
        sigma_axial = p * radius / (2.0 * thickness)
        points.append({"pressure_MPa": p / 1e6, "hoop_stress_MPa": sigma_hoop / 1e6, "axial_stress_MPa": sigma_axial / 1e6})
    return points, _series_meta("内压 (MPa)", [
        {"key": "hoop_stress_MPa", "label": "环向应力 (MPa)", "unit": "MPa"},
        {"key": "axial_stress_MPa", "label": "轴向应力 (MPa)", "unit": "MPa"},
    ])


def adapter_spring_energy(params: dict):
    """弹簧弹性势能：U=½kx²，扫描位移。"""
    stiffness = float(params.get("spring_constant", 1000.0))
    x_max = float(params.get("displacement_max_m", 0.1))
    n = 60
    points = []
    for i in range(n):
        x = x_max * i / (n - 1)
        u = 0.5 * stiffness * x * x
        points.append({"displacement_m": x, "energy_J": u})
    return points, _series_meta("位移 (m)", [{"key": "energy_J", "label": "弹性势能 (J)", "unit": "J"}])


def adapter_natural_frequency(params: dict):
    """弹簧-质量系统固有频率：f=(1/2π)√(k/m)，扫描质量。"""
    stiffness = float(params.get("spring_constant", 10000.0))
    m_min = float(params.get("mass_min_kg", 1.0))
    m_max = float(params.get("mass_max_kg", 100.0))
    n = 60
    points = []
    for i in range(n):
        m = m_min + (m_max - m_min) * i / (n - 1)
        f = math.sqrt(stiffness / m) / (2.0 * math.pi)
        points.append({"mass_kg": m, "frequency_hz": f})
    return points, _series_meta("质量 (kg)", [{"key": "frequency_hz", "label": "固有频率 (Hz)", "unit": "Hz"}])


def adapter_thermal_stress(params: dict):
    """热应力：σ=EαΔT，扫描温差。"""
    modulus = float(params.get("youngs_modulus_GPa", 200.0))
    alpha = float(params.get("expansion_coefficient", 1.2e-5))
    dt_max = float(params.get("temp_diff_max_K", 100.0))
    n = 60
    points = []
    for i in range(n):
        dt = dt_max * i / (n - 1)
        sigma = modulus * 1e9 * alpha * dt
        points.append({"temp_diff_K": dt, "stress_MPa": sigma / 1e6})
    return points, _series_meta("温差 (K)", [{"key": "stress_MPa", "label": "热应力 (MPa)", "unit": "MPa"}])


def adapter_fatigue_sn_curve(params: dict):
    """疲劳 S-N 曲线：N=C/S^m，扫描应力幅。"""
    c_constant = float(params.get("c_constant", 1e12))
    m_exponent = float(params.get("m_exponent", 3.0))
    s_min = float(params.get("stress_min_MPa", 50.0))
    s_max = float(params.get("stress_max_MPa", 400.0))
    n = 60
    points = []
    for i in range(n):
        s = s_min + (s_max - s_min) * i / (n - 1)
        cycles = c_constant / (s ** m_exponent)
        points.append({"stress_MPa": s, "cycles_to_failure": cycles})
    return points, _series_meta("应力幅 (MPa)", [{"key": "cycles_to_failure", "label": "疲劳寿命 N (次)", "unit": "次"}])


def adapter_von_mises_yield(params: dict):
    """冯·米塞斯屈服准则：σv=√(σ1²-σ1σ2+σ2²)，扫描第二主应力。"""
    sigma1 = float(params.get("sigma1_MPa", 200.0))
    sigma2_min = float(params.get("sigma2_min_MPa", -200.0))
    sigma2_max = float(params.get("sigma2_max_MPa", 200.0))
    yield_strength = float(params.get("yield_strength_MPa", 250.0))
    n = 60
    points = []
    for i in range(n):
        s2 = sigma2_min + (sigma2_max - sigma2_min) * i / (n - 1)
        von = math.sqrt(sigma1 ** 2 - sigma1 * s2 + s2 ** 2)
        points.append({"sigma2_MPa": s2, "von_mises_MPa": von, "yield_line": yield_strength})
    return points, _series_meta("第二主应力 σ2 (MPa)", [
        {"key": "von_mises_MPa", "label": "等效应力 σv (MPa)", "unit": "MPa"},
        {"key": "yield_line", "label": "屈服强度线", "unit": "MPa"},
    ])


# ---------------------------------------------------------------- 第十三轮扩充：材料科学

def adapter_mixture_density(params: dict):
    """混合密度（混合法则）：ρ=f1ρ1+(1-f1)ρ2，扫描组分比例。"""
    rho1 = float(params.get("density1", 8000.0))
    rho2 = float(params.get("density2", 2700.0))
    n = 60
    points = []
    for i in range(n):
        f = float(i) / (n - 1)
        rho = f * rho1 + (1.0 - f) * rho2
        points.append({"fraction1": f, "density": rho})
    return points, _series_meta("组分 1 比例 f1", [{"key": "density", "label": "混合密度 (kg/m³)", "unit": "kg/m³"}])


def adapter_composite_modulus(params: dict):
    """复合材料模量（混合法则上下限），扫描纤维体积分数。"""
    e_matrix = float(params.get("matrix_modulus_GPa", 3.0))
    e_fiber = float(params.get("fiber_modulus_GPa", 230.0))
    n = 60
    points = []
    for i in range(n):
        f = float(i) / (n - 1)
        e_upper = f * e_fiber + (1.0 - f) * e_matrix
        e_lower = 1.0 / (f / e_fiber + (1.0 - f) / e_matrix) if f > 0 and f < 1 else e_matrix
        points.append({"fiber_fraction": f, "upper_bound_GPa": e_upper, "lower_bound_GPa": e_lower})
    return points, _series_meta("纤维体积分数 f", [
        {"key": "upper_bound_GPa", "label": "上限（等应变）(GPa)", "unit": "GPa"},
        {"key": "lower_bound_GPa", "label": "下限（等应力）(GPa)", "unit": "GPa"},
    ])


def adapter_hall_petch(params: dict):
    """霍尔-佩奇效应：σy=σ0+k/√d，扫描晶粒尺寸。"""
    sigma0 = float(params.get("sigma0_MPa", 50.0))
    k = float(params.get("k_constant", 0.5))
    d_min = float(params.get("grain_min_um", 0.1))
    d_max = float(params.get("grain_max_um", 100.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        d = d_min * (d_max / d_min) ** ratio
        sigma = sigma0 + k / math.sqrt(d * 1e-6)
        points.append({"grain_size_um": d, "yield_strength_MPa": sigma})
    return points, _series_meta("晶粒尺寸 (μm)", [{"key": "yield_strength_MPa", "label": "屈服强度 (MPa)", "unit": "MPa"}])


def adapter_fick_diffusion(params: dict):
    """菲克扩散：C=C0·erfc(x/(2√Dt))，扫描位置。"""
    c0 = float(params.get("surface_concentration", 1.0))
    diffusivity = float(params.get("diffusivity", 1e-11))
    time_s = float(params.get("time_s", 3600.0))
    x_max = float(params.get("x_max_mm", 2.0))
    n = 80
    points = []
    for i in range(n):
        x = x_max * i / (n - 1)
        x_m = x * 1e-3
        c = c0 * math.erfc(x_m / (2.0 * math.sqrt(diffusivity * time_s)))
        points.append({"position_mm": x, "concentration": c})
    return points, _series_meta("位置 (mm)", [{"key": "concentration", "label": "相对浓度 C/C0", "unit": "1"}])


def adapter_gibbs_phase_rule(params: dict):
    """吉布斯相律：F=C-P+2，扫描相数。"""
    components = int(params.get("components", 2))
    p_max = int(params.get("phases_max", 5))
    points = []
    for p in range(1, p_max + 1):
        f = components - p + 2
        points.append({"phases": p, "degrees_of_freedom": f})
    return points, _series_meta("相数 P", [{"key": "degrees_of_freedom", "label": "自由度 F", "unit": "1"}])


def adapter_lever_rule(params: dict):
    """杠杆定律：两相相对含量，扫描合金成分。"""
    alpha_composition = float(params.get("alpha_composition", 10.0))
    beta_composition = float(params.get("beta_composition", 90.0))
    n = 60
    points = []
    for i in range(n):
        c0 = alpha_composition + (beta_composition - alpha_composition) * i / (n - 1)
        frac_beta = (c0 - alpha_composition) / (beta_composition - alpha_composition) if beta_composition != alpha_composition else 0.0
        points.append({"alloy_composition": c0, "alpha_fraction": 1.0 - frac_beta, "beta_fraction": frac_beta})
    return points, _series_meta("合金成分 C0 (%)", [
        {"key": "alpha_fraction", "label": "α 相含量", "unit": "1"},
        {"key": "beta_fraction", "label": "β 相含量", "unit": "1"},
    ])


def adapter_crystal_density(params: dict):
    """晶体密度：ρ=nM/(NA·Vcell)，扫描摩尔质量。"""
    atoms_per_cell = float(params.get("atoms_per_cell", 4.0))
    cell_volume = float(params.get("cell_volume_m3", 6.6e-29))
    m_min = float(params.get("molar_mass_min", 20.0))
    m_max = float(params.get("molar_mass_max", 200.0))
    na = 6.02214076e23
    n = 60
    points = []
    for i in range(n):
        m = m_min + (m_max - m_min) * i / (n - 1)
        rho = atoms_per_cell * m * 1e-3 / (na * cell_volume)
        points.append({"molar_mass": m, "density": rho})
    return points, _series_meta("摩尔质量 (g/mol)", [{"key": "density", "label": "晶体密度 (kg/m³)", "unit": "kg/m³"}])


def adapter_thermal_diffusivity(params: dict):
    """热扩散率：α=k/(ρc)，扫描导热系数。"""
    density = float(params.get("density", 7800.0))
    specific_heat = float(params.get("specific_heat", 450.0))
    k_max = float(params.get("conductivity_max", 400.0))
    n = 60
    points = []
    for i in range(n):
        k = k_max * i / (n - 1)
        alpha = k / (density * specific_heat)
        points.append({"conductivity": k, "diffusivity": alpha})
    return points, _series_meta("导热系数 (W/(m·K))", [{"key": "diffusivity", "label": "热扩散率 (m²/s)", "unit": "m²/s"}])


def adapter_creep_rate(params: dict):
    """蠕变速率：ε̇=Aσⁿexp(-Q/RT)，扫描应力。"""
    a = float(params.get("a_constant", 1e-12))
    n_exp = float(params.get("n_exponent", 5.0))
    q = float(params.get("activation_energy_kj", 300.0))
    temp_k = float(params.get("temperature_K", 1000.0))
    s_min = float(params.get("stress_min_MPa", 10.0))
    s_max = float(params.get("stress_max_MPa", 200.0))
    r = 8.314
    n = 60
    points = []
    for i in range(n):
        s = s_min + (s_max - s_min) * i / (n - 1)
        rate = a * (s ** n_exp) * math.exp(-q * 1000.0 / (r * temp_k))
        points.append({"stress_MPa": s, "creep_rate": rate})
    return points, _series_meta("应力 (MPa)", [{"key": "creep_rate", "label": "稳态蠕变速率 (1/s)", "unit": "1/s"}])


def adapter_ductile_brittle(params: dict):
    """韧脆转变：冲击功随温度 tanh 转变，扫描温度。"""
    upper_energy = float(params.get("upper_shelf_J", 200.0))
    lower_energy = float(params.get("lower_shelf_J", 20.0))
    transition_temp = float(params.get("transition_temp_C", 0.0))
    width = float(params.get("transition_width_C", 20.0))
    t_min = float(params.get("temp_min_C", -100.0))
    t_max = float(params.get("temp_max_C", 100.0))
    n = 80
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        frac = 0.5 * (1.0 + math.tanh((t - transition_temp) / width))
        energy = lower_energy + (upper_energy - lower_energy) * frac
        points.append({"temp_C": t, "impact_energy_J": energy})
    return points, _series_meta("温度 (°C)", [{"key": "impact_energy_J", "label": "冲击功 (J)", "unit": "J"}])


def adapter_oxidation_growth(params: dict):
    """氧化膜抛物线生长：x²=kp·t，扫描时间。"""
    kp = float(params.get("parabolic_constant", 1e-13))
    hours = float(params.get("hours", 100.0))
    n = 80
    points = []
    for i in range(n):
        t = hours * 3600.0 * i / (n - 1)
        x = math.sqrt(kp * t)
        points.append({"time_h": t / 3600.0, "thickness_um": x * 1e6})
    return points, _series_meta("时间 (小时)", [{"key": "thickness_um", "label": "氧化膜厚度 (μm)", "unit": "μm"}])


def adapter_intrinsic_carrier(params: dict):
    """本征载流子浓度：ni∝T^1.5·exp(-Eg/2kT)，扫描温度。"""
    bandgap_ev = float(params.get("bandgap_eV", 1.12))
    t_min = float(params.get("temp_min_K", 200.0))
    t_max = float(params.get("temp_max_K", 600.0))
    kb = 8.617333262145e-5
    n = 60
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        ni = 2.5e19 * (t ** 1.5) * math.exp(-bandgap_ev / (2.0 * kb * t))
        points.append({"temp_K": t, "carrier_concentration": ni})
    return points, _series_meta("温度 (K)", [{"key": "carrier_concentration", "label": "本征载流子浓度 (1/cm³)", "unit": "1/cm³"}])


def adapter_avrami_transformation(params: dict):
    """阿夫拉米相变动力学：f=1-exp(-ktⁿ)，扫描时间。"""
    k = float(params.get("rate_constant", 0.01))
    n_exp = float(params.get("n_exponent", 3.0))
    minutes = float(params.get("minutes", 60.0))
    n = 100
    points = []
    for i in range(n):
        t = minutes * i / (n - 1)
        f = 1.0 - math.exp(-k * (t ** n_exp))
        points.append({"t_min": t, "fraction_transformed": f})
    return points, _series_meta("时间 (分钟)", [{"key": "fraction_transformed", "label": "相变分数 f", "unit": "1"}])


def adapter_grain_growth(params: dict):
    """晶粒长大：d²-d0²=Kt，扫描时间。"""
    d0 = float(params.get("initial_grain_um", 10.0))
    k = float(params.get("growth_constant", 0.5))
    hours = float(params.get("hours", 100.0))
    n = 80
    points = []
    for i in range(n):
        t = hours * i / (n - 1)
        d = math.sqrt(d0 * d0 + k * t)
        points.append({"time_h": t, "grain_size_um": d})
    return points, _series_meta("时间 (小时)", [{"key": "grain_size_um", "label": "晶粒尺寸 (μm)", "unit": "μm"}])


def adapter_specific_strength(params: dict):
    """比强度：σ/ρ，扫描强度。"""
    density = float(params.get("density", 4500.0))
    s_min = float(params.get("strength_min_MPa", 200.0))
    s_max = float(params.get("strength_max_MPa", 2000.0))
    n = 60
    points = []
    for i in range(n):
        s = s_min + (s_max - s_min) * i / (n - 1)
        spec = s * 1e6 / density
        points.append({"strength_MPa": s, "specific_strength": spec})
    return points, _series_meta("抗拉强度 (MPa)", [{"key": "specific_strength", "label": "比强度 (N·m/kg)", "unit": "N·m/kg"}])


# ---------------------------------------------------------------- 第十四轮扩充：控制理论

def adapter_step_response_first(params: dict):
    """一阶系统阶跃响应：y=K(1-e^(-t/τ))，时间演化。"""
    gain = float(params.get("gain", 1.0))
    tau = float(params.get("time_constant", 2.0))
    seconds = float(params.get("seconds", 20.0))
    dt = 0.05
    n = int(seconds / dt)
    points = []
    for i in range(n + 1):
        t = i * dt
        y = gain * (1.0 - math.exp(-t / tau))
        points.append({"t_s": t, "output": y, "reference": gain})
    return points, _series_meta("时间 (s)", [
        {"key": "output", "label": "系统输出 y(t)", "unit": "1"},
        {"key": "reference", "label": "目标值", "unit": "1"},
    ])


def adapter_impulse_response_first(params: dict):
    """一阶系统脉冲响应：y=(K/τ)e^(-t/τ)，时间演化。"""
    gain = float(params.get("gain", 1.0))
    tau = float(params.get("time_constant", 2.0))
    seconds = float(params.get("seconds", 15.0))
    dt = 0.05
    n = int(seconds / dt)
    points = []
    for i in range(n + 1):
        t = i * dt
        y = (gain / tau) * math.exp(-t / tau)
        points.append({"t_s": t, "output": y})
    return points, _series_meta("时间 (s)", [{"key": "output", "label": "脉冲响应 y(t)", "unit": "1"}])


def adapter_step_response_second(params: dict):
    """二阶欠阻尼阶跃响应，时间演化。"""
    omega = float(params.get("natural_freq", 2.0))
    zeta = float(params.get("damping_ratio", 0.3))
    seconds = float(params.get("seconds", 15.0))
    dt = 0.02
    n = int(seconds / dt)
    wd = omega * math.sqrt(max(0.0, 1.0 - zeta * zeta))
    points = []
    for i in range(n + 1):
        t = i * dt
        if wd > 0:
            y = 1.0 - math.exp(-zeta * omega * t) / math.sqrt(1.0 - zeta * zeta) * math.sin(wd * t + math.acos(zeta))
        else:
            y = 1.0 - (1.0 + omega * t) * math.exp(-omega * t)
        points.append({"t_s": t, "output": y, "reference": 1.0})
    return points, _series_meta("时间 (s)", [
        {"key": "output", "label": "系统输出 y(t)", "unit": "1"},
        {"key": "reference", "label": "目标值", "unit": "1"},
    ])


def adapter_overshoot_vs_damping(params: dict):
    """超调量与阻尼比关系：OS=exp(-πζ/√(1-ζ²))，扫描 ζ。"""
    zeta_min = float(params.get("zeta_min", 0.05))
    zeta_max = float(params.get("zeta_max", 0.95))
    n = 60
    points = []
    for i in range(n):
        zeta = zeta_min + (zeta_max - zeta_min) * i / (n - 1)
        os_pct = math.exp(-math.pi * zeta / math.sqrt(1.0 - zeta * zeta)) * 100.0
        points.append({"damping_ratio": zeta, "overshoot_percent": os_pct})
    return points, _series_meta("阻尼比 ζ", [{"key": "overshoot_percent", "label": "超调量 (%)", "unit": "%"}])


def adapter_pid_controller(params: dict):
    """PID 控制闭环阶跃响应（一阶被控对象），时间演化。"""
    kp = float(params.get("kp", 3.0))
    ki = float(params.get("ki", 0.5))
    kd = float(params.get("kd", 1.0))
    tau = float(params.get("plant_tau", 2.0))
    gain = float(params.get("plant_gain", 1.0))
    seconds = float(params.get("seconds", 30.0))
    dt = 0.02
    n = int(seconds / dt)
    y = 0.0
    integral = 0.0
    prev_error = 0.0
    points = []
    for i in range(n + 1):
        t = i * dt
        err = 1.0 - y
        integral += err * dt
        derivative = (err - prev_error) / dt
        u = kp * err + ki * integral + kd * derivative
        u = max(-50.0, min(u, 50.0))
        y += (gain * u - y) / tau * dt
        prev_error = err
        if i % 5 == 0:
            points.append({"t_s": t, "output": y, "reference": 1.0})
    return points, _series_meta("时间 (s)", [
        {"key": "output", "label": "PID 闭环输出", "unit": "1"},
        {"key": "reference", "label": "目标值", "unit": "1"},
    ])


def adapter_root_locus(params: dict):
    """根轨迹：K/(s(s+a)) 闭环极点随增益变化。"""
    a = float(params.get("pole_a", 4.0))
    k_max = float(params.get("gain_max", 20.0))
    n = 80
    points = []
    for i in range(n):
        k = k_max * i / (n - 1)
        disc = a * a / 4.0 - k
        if disc >= 0:
            re1 = -a / 2.0 + math.sqrt(disc)
            re2 = -a / 2.0 - math.sqrt(disc)
            points.append({"gain_k": k, "pole1_real": re1, "pole1_imag": 0.0, "pole2_real": re2, "pole2_imag": 0.0})
        else:
            imag = math.sqrt(-disc)
            points.append({"gain_k": k, "pole1_real": -a / 2.0, "pole1_imag": imag, "pole2_real": -a / 2.0, "pole2_imag": -imag})
    return points, _series_meta("增益 K", [
        {"key": "pole1_real", "label": "极点1 实部", "unit": "1"},
        {"key": "pole1_imag", "label": "极点1 虚部", "unit": "1"},
        {"key": "pole2_real", "label": "极点2 实部", "unit": "1"},
    ])


def adapter_bode_first(params: dict):
    """一阶系统伯德图：幅频与相频，扫描频率。"""
    tau = float(params.get("time_constant", 1.0))
    w_min = float(params.get("w_min", 0.01))
    w_max = float(params.get("w_max", 100.0))
    n = 80
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        w = w_min * (w_max / w_min) ** ratio
        mag_db = -10.0 * math.log10(1.0 + (w * tau) ** 2)
        phase = -math.degrees(math.atan(w * tau))
        points.append({"freq": w, "magnitude_db": mag_db, "phase_deg": phase})
    return points, _series_meta("频率 ω (rad/s)", [
        {"key": "magnitude_db", "label": "幅值 (dB)", "unit": "dB"},
        {"key": "phase_deg", "label": "相位 (度)", "unit": "度"},
    ])


def adapter_bode_second(params: dict):
    """二阶系统幅频特性（共振峰），扫描频率。"""
    omega = float(params.get("natural_freq", 2.0))
    zeta = float(params.get("damping_ratio", 0.2))
    w_min = float(params.get("w_min", 0.05))
    w_max = float(params.get("w_max", 20.0))
    n = 100
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        w = w_min * (w_max / w_min) ** ratio
        r = w / omega
        mag = 1.0 / math.sqrt((1.0 - r * r) ** 2 + (2.0 * zeta * r) ** 2)
        points.append({"freq": w, "magnitude": mag})
    return points, _series_meta("频率 ω (rad/s)", [{"key": "magnitude", "label": "幅值 |G|", "unit": "1"}])


def adapter_nyquist_plot(params: dict):
    """奈奎斯特图：1/((s+1)(s+2)) 实部虚部随频率变化。"""
    w_min = float(params.get("w_min", 0.05))
    w_max = float(params.get("w_max", 50.0))
    n = 100
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        w = w_min * (w_max / w_min) ** ratio
        denom = (1j * w + 1.0) * (1j * w + 2.0)
        g = 1.0 / denom
        points.append({"freq": w, "real": g.real, "imag": g.imag})
    return points, _series_meta("频率 ω (rad/s)", [
        {"key": "real", "label": "实部", "unit": "1"},
        {"key": "imag", "label": "虚部", "unit": "1"},
    ])


def adapter_stability_margin(params: dict):
    """稳定裕度：K/(s(s+1)) 的相位裕度随增益变化。"""
    k_min = float(params.get("gain_min", 0.5))
    k_max = float(params.get("gain_max", 10.0))
    n = 60
    points = []
    for i in range(n):
        k = k_min + (k_max - k_min) * i / (n - 1)
        wc = math.sqrt((math.sqrt(1.0 + 4.0 * k * k) - 1.0) / 2.0)
        pm = 90.0 - math.degrees(math.atan(wc))
        points.append({"gain_k": k, "phase_margin_deg": pm, "crossover_freq": wc})
    return points, _series_meta("增益 K", [
        {"key": "phase_margin_deg", "label": "相位裕度 (度)", "unit": "度"},
        {"key": "crossover_freq", "label": "穿越频率 (rad/s)", "unit": "rad/s"},
    ])


def adapter_lead_compensator(params: dict):
    """超前校正最大相位：φm=asin((α-1)/(α+1))，扫描 α。"""
    alpha_min = float(params.get("alpha_min", 1.1))
    alpha_max = float(params.get("alpha_max", 50.0))
    n = 60
    points = []
    for i in range(n):
        alpha = alpha_min + (alpha_max - alpha_min) * i / (n - 1)
        phi = math.degrees(math.asin((alpha - 1.0) / (alpha + 1.0)))
        points.append({"alpha": alpha, "max_phase_deg": phi})
    return points, _series_meta("α", [{"key": "max_phase_deg", "label": "最大超前相位 (度)", "unit": "度"}])


def adapter_state_space_sim(params: dict):
    """状态空间仿真：二阶系统自由响应，时间演化。"""
    x1_0 = float(params.get("x1_initial", 1.0))
    x2_0 = float(params.get("x2_initial", 0.0))
    a11 = float(params.get("a11", 0.0))
    a12 = float(params.get("a12", 1.0))
    a21 = float(params.get("a21", -4.0))
    a22 = float(params.get("a22", -0.6))
    seconds = float(params.get("seconds", 10.0))
    dt = 0.01
    n = int(seconds / dt)
    x1, x2 = x1_0, x2_0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 5 == 0:
            points.append({"t_s": t, "x1": x1, "x2": x2})
        dx1 = a11 * x1 + a12 * x2
        dx2 = a21 * x1 + a22 * x2
        x1 += dx1 * dt
        x2 += dx2 * dt
        if abs(x1) > 1e12 or abs(x2) > 1e12:
            x1 = max(-1e12, min(x1, 1e12))
            x2 = max(-1e12, min(x2, 1e12))
    return points, _series_meta("时间 (s)", [
        {"key": "x1", "label": "状态 x1", "unit": "1"},
        {"key": "x2", "label": "状态 x2", "unit": "1"},
    ])


def adapter_lqr_control(params: dict):
    """LQR 最优控制：双积分器闭环响应，时间演化。"""
    q_weight = float(params.get("q_weight", 1.0))
    r_weight = float(params.get("r_weight", 0.1))
    x1_0 = float(params.get("x1_initial", 1.0))
    seconds = float(params.get("seconds", 8.0))
    dt = 0.01
    n = int(seconds / dt)
    k1 = math.sqrt(q_weight / r_weight)
    k2 = math.sqrt(2.0 * k1 * q_weight / r_weight)
    x1, x2 = x1_0, 0.0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 5 == 0:
            points.append({"t_s": t, "position": x1, "velocity": x2})
        u = -k1 * x1 - k2 * x2
        x2 += u * dt
        x1 += x2 * dt
    return points, _series_meta("时间 (s)", [
        {"key": "position", "label": "位置 x1", "unit": "1"},
        {"key": "velocity", "label": "速度 x2", "unit": "1"},
    ])


def adapter_observer_estimation(params: dict):
    """龙伯格观测器：估计误差指数收敛，时间演化。"""
    gain_l = float(params.get("observer_gain", 3.0))
    x0_true = float(params.get("true_state", 1.0))
    x0_est = float(params.get("estimated_state", 0.0))
    seconds = float(params.get("seconds", 5.0))
    dt = 0.01
    n = int(seconds / dt)
    x_true = x0_true
    x_est = x0_est
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 5 == 0:
            points.append({"t_s": t, "true_state": x_true, "estimated_state": x_est})
        y = x_true
        x_est += gain_l * (y - x_est) * dt
        x_true += 0.0
    return points, _series_meta("时间 (s)", [
        {"key": "true_state", "label": "真实状态", "unit": "1"},
        {"key": "estimated_state", "label": "观测器估计", "unit": "1"},
    ])


def adapter_integral_windup(params: dict):
    """积分饱和：有/无抗饱和的 PI 闭环对比。"""
    kp = float(params.get("kp", 2.0))
    ki = float(params.get("ki", 1.0))
    saturation = float(params.get("actuator_limit", 1.5))
    seconds = float(params.get("seconds", 20.0))
    dt = 0.02
    n = int(seconds / dt)
    y_plain, i_plain = 0.0, 0.0
    y_aw, i_aw = 0.0, 0.0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 10 == 0:
            points.append({"t_s": t, "with_windup": y_plain, "anti_windup": y_aw})
        err_plain = 1.0 - y_plain
        i_plain += err_plain * dt
        u_plain = kp * err_plain + ki * i_plain
        u_plain = max(-saturation, min(u_plain, saturation))
        y_plain += (u_plain - y_plain) * dt
        err_aw = 1.0 - y_aw
        i_aw += err_aw * dt
        u_aw = kp * err_aw + ki * i_aw
        u_sat = max(-saturation, min(u_aw, saturation))
        y_aw += (u_sat - y_aw) * dt
        i_aw += (u_sat - u_aw) * dt * 0.5
    return points, _series_meta("时间 (s)", [
        {"key": "with_windup", "label": "有积分饱和", "unit": "1"},
        {"key": "anti_windup", "label": "抗积分饱和", "unit": "1"},
    ])


# ---------------------------------------------------------------- 第十五轮扩充：信号处理

def adapter_sine_waveform(params: dict):
    """正弦波形：y=A·sin(2πft+φ)，时间演化。"""
    amplitude = float(params.get("amplitude", 1.0))
    freq = float(params.get("freq_hz", 2.0))
    phase = float(params.get("phase_deg", 0.0))
    seconds = float(params.get("seconds", 1.0))
    n = 100
    points = []
    for i in range(n):
        t = seconds * i / (n - 1)
        y = amplitude * math.sin(2.0 * math.pi * freq * t + math.radians(phase))
        points.append({"t_s": t, "amplitude": y})
    return points, _series_meta("时间 (s)", [{"key": "amplitude", "label": "幅值", "unit": "1"}])


def adapter_fourier_square_wave(params: dict):
    """傅里叶合成方波：奇次谐波叠加，扫描谐波数。"""
    harmonics = int(params.get("harmonics", 10))
    n = 200
    points = []
    for i in range(n):
        t = 2.0 * i / (n - 1)
        y = 0.0
        for k in range(1, harmonics * 2, 2):
            y += math.sin(2.0 * math.pi * k * t) / k
        y *= 4.0 / math.pi
        points.append({"t": t, "waveform": y})
    return points, _series_meta("时间", [{"key": "waveform", "label": "合成方波", "unit": "1"}])


def adapter_fft_spectrum(params: dict):
    """FFT 频谱：双音信号幅频谱。"""
    f1 = float(params.get("freq1_hz", 5.0))
    f2 = float(params.get("freq2_hz", 20.0))
    n = 256
    fs = 100.0
    samples = [math.sin(2.0 * math.pi * f1 * i / fs) + 0.5 * math.sin(2.0 * math.pi * f2 * i / fs) for i in range(n)]
    points = []
    for k in range(n // 2):
        re = sum(samples[i] * math.cos(2.0 * math.pi * k * i / n) for i in range(n))
        im = -sum(samples[i] * math.sin(2.0 * math.pi * k * i / n) for i in range(n))
        mag = math.sqrt(re * re + im * im) / n
        points.append({"freq_hz": k * fs / n, "magnitude": mag})
    return points, _series_meta("频率 (Hz)", [{"key": "magnitude", "label": "幅值谱 |X(f)|", "unit": "1"}])


def adapter_amplitude_modulation(params: dict):
    """幅度调制：AM 波形与包络。"""
    carrier_hz = float(params.get("carrier_hz", 20.0))
    message_hz = float(params.get("message_hz", 2.0))
    mod_index = float(params.get("modulation_index", 0.8))
    seconds = float(params.get("seconds", 1.0))
    n = 200
    points = []
    for i in range(n):
        t = seconds * i / (n - 1)
        envelope = 1.0 + mod_index * math.sin(2.0 * math.pi * message_hz * t)
        carrier = math.sin(2.0 * math.pi * carrier_hz * t)
        points.append({"t_s": t, "am_signal": envelope * carrier, "envelope": envelope})
    return points, _series_meta("时间 (s)", [
        {"key": "am_signal", "label": "AM 已调信号", "unit": "1"},
        {"key": "envelope", "label": "包络", "unit": "1"},
    ])


def adapter_frequency_modulation(params: dict):
    """频率调制：FM 波形，扫描时间。"""
    carrier_hz = float(params.get("carrier_hz", 10.0))
    message_hz = float(params.get("message_hz", 1.0))
    mod_index = float(params.get("modulation_index", 5.0))
    seconds = float(params.get("seconds", 1.0))
    n = 200
    points = []
    for i in range(n):
        t = seconds * i / (n - 1)
        y = math.sin(2.0 * math.pi * carrier_hz * t + mod_index * math.sin(2.0 * math.pi * message_hz * t))
        points.append({"t_s": t, "fm_signal": y})
    return points, _series_meta("时间 (s)", [{"key": "fm_signal", "label": "FM 已调信号", "unit": "1"}])


def adapter_sampling_theorem(params: dict):
    """采样定理与混叠：观测频率 vs 信号频率（超过奈奎斯特折叠）。"""
    fs = float(params.get("sampling_rate_hz", 100.0))
    f_min = float(params.get("signal_min_hz", 5.0))
    f_max = float(params.get("signal_max_hz", 150.0))
    n = 80
    points = []
    for i in range(n):
        f = f_min + (f_max - f_min) * i / (n - 1)
        k = round(f / fs)
        alias = abs(f - k * fs)
        points.append({"signal_freq_hz": f, "observed_freq_hz": alias, "nyquist": fs / 2.0})
    return points, _series_meta("信号频率 (Hz)", [
        {"key": "observed_freq_hz", "label": "采样后观测频率", "unit": "Hz"},
        {"key": "nyquist", "label": "奈奎斯特频率", "unit": "Hz"},
    ])


def adapter_butterworth_filter(params: dict):
    """巴特沃斯低通：|H|=1/√(1+(f/fc)^2n)，扫描频率。"""
    cutoff = float(params.get("cutoff_hz", 10.0))
    order = float(params.get("order", 4.0))
    f_min = float(params.get("freq_min_hz", 0.1))
    f_max = float(params.get("freq_max_hz", 1000.0))
    n = 80
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        f = f_min * (f_max / f_min) ** ratio
        mag = 1.0 / math.sqrt(1.0 + (f / cutoff) ** (2.0 * order))
        points.append({"freq_hz": f, "magnitude": mag})
    return points, _series_meta("频率 (Hz)", [{"key": "magnitude", "label": "幅频响应 |H(f)|", "unit": "1"}])


def adapter_convolution_demo(params: dict):
    """卷积演示：矩形脉冲自卷积成三角波。"""
    width = float(params.get("pulse_width", 20.0))
    n = 100
    points = []
    for i in range(n):
        x = -50.0 + 100.0 * i / (n - 1)
        rect = 1.0 if abs(x) <= width / 2.0 else 0.0
        tri = max(0.0, width - abs(x))
        points.append({"x": x, "rect": rect, "triangle": tri / width if width > 0 else 0.0})
    return points, _series_meta("x", [
        {"key": "rect", "label": "矩形脉冲", "unit": "1"},
        {"key": "triangle", "label": "卷积结果（三角）", "unit": "1"},
    ])


def adapter_window_functions(params: dict):
    """窗函数：矩形/汉宁/汉明窗形状对比。"""
    n = 100
    points = []
    for i in range(n):
        x = float(i) / (n - 1)
        rect = 1.0
        hann = 0.5 * (1.0 - math.cos(2.0 * math.pi * x))
        hamming = 0.54 - 0.46 * math.cos(2.0 * math.pi * x)
        points.append({"x": x, "rect": rect, "hann": hann, "hamming": hamming})
    return points, _series_meta("采样点 x", [
        {"key": "rect", "label": "矩形窗", "unit": "1"},
        {"key": "hann", "label": "汉宁窗", "unit": "1"},
        {"key": "hamming", "label": "汉明窗", "unit": "1"},
    ])


def adapter_cross_correlation(params: dict):
    """互相关：延迟信号的相关峰出现在延迟处。"""
    delay = float(params.get("delay_samples", 20.0))
    rng = random.Random(42)
    n = 200
    signal = [math.sin(2.0 * math.pi * i / 25.0) + 0.3 * rng.gauss(0, 1) for i in range(n)]
    shifted = [signal[i - int(delay)] if i - int(delay) >= 0 else 0.0 for i in range(n)]
    points = []
    for lag in range(-n // 2, n // 2):
        corr = sum(signal[i] * (shifted[i + lag] if 0 <= i + lag < n else 0.0) for i in range(n))
        points.append({"lag": lag, "correlation": corr / n})
    return points, _series_meta("滞后 lag", [{"key": "correlation", "label": "互相关值", "unit": "1"}])


def adapter_moving_average_fir(params: dict):
    """滑动平均滤波：含噪信号滤波前后对比。"""
    window = int(params.get("window_size", 9))
    rng = random.Random(7)
    n = 120
    raw = [math.sin(2.0 * math.pi * i / 20.0) + 0.6 * rng.gauss(0, 1) for i in range(n)]
    points = []
    for i in range(n):
        lo = max(0, i - window // 2)
        hi = min(n, i + window // 2 + 1)
        filtered = sum(raw[lo:hi]) / (hi - lo)
        points.append({"sample": i, "raw": raw[i], "filtered": filtered})
    return points, _series_meta("采样点", [
        {"key": "raw", "label": "含噪信号", "unit": "1"},
        {"key": "filtered", "label": "滤波后", "unit": "1"},
    ])


def adapter_short_time_energy(params: dict):
    """短时能量：调幅信号的包络能量随时间变化。"""
    seconds = float(params.get("seconds", 2.0))
    n = 400
    points = []
    for i in range(n):
        t = seconds * i / (n - 1)
        envelope = 0.5 + 0.5 * math.sin(2.0 * math.pi * 0.5 * t)
        energy = envelope ** 2
        points.append({"t_s": t, "energy": energy})
    return points, _series_meta("时间 (s)", [{"key": "energy", "label": "短时能量", "unit": "1"}])


def adapter_noise_filtering(params: dict):
    """滤波降噪：输出信噪比随滤波强度变化。"""
    rng = random.Random(11)
    n = 300
    clean = [math.sin(2.0 * math.pi * i / 15.0) for i in range(n)]
    noisy = [clean[i] + rng.gauss(0, 1) for i in range(n)]
    points = []
    for w in range(1, 41):
        errs = []
        for i in range(n):
            lo = max(0, i - w)
            hi = min(n, i + w + 1)
            filtered = sum(noisy[lo:hi]) / (hi - lo)
            errs.append((filtered - clean[i]) ** 2)
        mse = sum(errs) / n
        snr = 10.0 * math.log10(1.0 / mse) if mse > 0 else 100.0
        points.append({"window_size": w, "output_snr_db": snr})
    return points, _series_meta("滤波窗口", [{"key": "output_snr_db", "label": "输出信噪比 (dB)", "unit": "dB"}])


def adapter_dft_basics(params: dict):
    """DFT 基础：纯正弦的频谱峰值位于对应频率。"""
    freq = float(params.get("freq_hz", 8.0))
    n = 128
    fs = 64.0
    samples = [math.sin(2.0 * math.pi * freq * i / fs) for i in range(n)]
    points = []
    for k in range(n // 2):
        re = sum(samples[i] * math.cos(2.0 * math.pi * k * i / n) for i in range(n))
        im = -sum(samples[i] * math.sin(2.0 * math.pi * k * i / n) for i in range(n))
        mag = math.sqrt(re * re + im * im) / n
        points.append({"freq_hz": k * fs / n, "magnitude": mag})
    return points, _series_meta("频率 (Hz)", [{"key": "magnitude", "label": "DFT 幅值", "unit": "1"}])


def adapter_nyquist_alias(params: dict):
    """奈奎斯特混叠：折叠频率 f'=|f-nfs|，扫描信号频率。"""
    fs = float(params.get("sampling_rate_hz", 44.1))
    f_min = float(params.get("signal_min_hz", 1.0))
    f_max = float(params.get("signal_max_hz", 80.0))
    n = 100
    points = []
    for i in range(n):
        f = f_min + (f_max - f_min) * i / (n - 1)
        alias = abs(f - round(f / fs) * fs)
        points.append({"signal_freq_hz": f, "alias_freq_hz": alias})
    return points, _series_meta("信号频率 (Hz)", [{"key": "alias_freq_hz", "label": "混叠频率 (kHz)", "unit": "kHz"}])


def adapter_quantization_noise(params: dict):
    """量化噪声：SNR≈6.02N+1.76 dB，扫描位数。"""
    bits_max = int(params.get("bits_max", 24))
    points = []
    for b in range(1, bits_max + 1):
        snr = 6.02 * b + 1.76
        points.append({"bits": b, "snr_db": snr})
    return points, _series_meta("量化位数 N", [{"key": "snr_db", "label": "信噪比 (dB)", "unit": "dB"}])


# ---------------------------------------------------------------- 第十六轮扩充：量子基础

def adapter_photoelectric_effect(params: dict):
    """光电效应：Ek=hf-W，扫描光频率。"""
    work_function_ev = float(params.get("work_function_eV", 2.3))
    f_min = float(params.get("freq_min_hz", 1e14))
    f_max = float(params.get("freq_max_hz", 1e15))
    h_ev = 4.135667696e-15
    n = 60
    points = []
    for i in range(n):
        f = f_min + (f_max - f_min) * i / (n - 1)
        ek = max(0.0, h_ev * f - work_function_ev)
        points.append({"freq_hz": f, "kinetic_energy_eV": ek})
    return points, _series_meta("光频率 (Hz)", [{"key": "kinetic_energy_eV", "label": "光电子动能 (eV)", "unit": "eV"}])


def adapter_de_broglie_wavelength(params: dict):
    """德布罗意波长：λ=h/p，扫描速度。"""
    mass_kg = float(params.get("mass_kg", 9.11e-31))
    v_min = float(params.get("velocity_min_m_s", 1000.0))
    v_max = float(params.get("velocity_max_m_s", 1000000.0))
    h = 6.62607015e-34
    n = 60
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        wavelength = h / (mass_kg * v)
        points.append({"velocity_m_s": v, "wavelength_m": wavelength})
    return points, _series_meta("速度 (m/s)", [{"key": "wavelength_m", "label": "德布罗意波长 (m)", "unit": "m"}])


def adapter_uncertainty_principle(params: dict):
    """不确定性原理：Δx≥ħ/(2Δp)，扫描动量不确定度。"""
    dp_min = float(params.get("dp_min", 1e-27))
    dp_max = float(params.get("dp_max", 1e-22))
    hbar = 1.054571817e-34
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        dp = dp_min * (dp_max / dp_min) ** ratio
        dx_min = hbar / (2.0 * dp)
        points.append({"dp": dp, "dx_min": dx_min})
    return points, _series_meta("动量不确定度 Δp (kg·m/s)", [{"key": "dx_min", "label": "位置不确定度下限 Δx (m)", "unit": "m"}])


def adapter_particle_in_box(params: dict):
    """一维无限深势阱：En=n²h²/(8mL²)，扫描能级。"""
    mass_kg = float(params.get("mass_kg", 9.11e-31))
    length = float(params.get("length_nm", 0.5))
    n_max = int(params.get("level_max", 10))
    h = 6.62607015e-34
    ev = 1.602176634e-19
    points = []
    for n in range(1, n_max + 1):
        energy = n * n * h * h / (8.0 * mass_kg * (length * 1e-9) ** 2) / ev
        points.append({"level_n": n, "energy_eV": energy})
    return points, _series_meta("能级 n", [{"key": "energy_eV", "label": "能量 (eV)", "unit": "eV"}])


def adapter_hydrogen_spectrum(params: dict):
    """氢原子光谱（巴耳末系）：1/λ=R(1/4-1/n²)，扫描上能级。"""
    n_max = int(params.get("level_max", 15))
    rydberg = 1.0973731568160e7
    points = []
    for n in range(3, n_max + 1):
        wavelength = 1.0 / (rydberg * (1.0 / 4.0 - 1.0 / (n * n)))
        points.append({"upper_level": n, "wavelength_nm": wavelength * 1e9})
    return points, _series_meta("上能级 n", [{"key": "wavelength_nm", "label": "谱线波长 (nm)", "unit": "nm"}])


def adapter_wien_displacement(params: dict):
    """维恩位移定律：λmax=b/T，扫描温度。"""
    t_min = float(params.get("temp_min_K", 500.0))
    t_max = float(params.get("temp_max_K", 10000.0))
    b = 2.897771955e-3
    n = 60
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        lam = b / t
        points.append({"temp_K": t, "peak_wavelength_nm": lam * 1e9})
    return points, _series_meta("温度 (K)", [{"key": "peak_wavelength_nm", "label": "峰值波长 (nm)", "unit": "nm"}])


def adapter_quantum_tunneling(params: dict):
    """量子隧穿：T≈e^(-2κL)，扫描势垒宽度。"""
    energy_ev = float(params.get("particle_energy_eV", 1.0))
    barrier_ev = float(params.get("barrier_height_eV", 2.0))
    l_max = float(params.get("width_max_nm", 2.0))
    mass_kg = float(params.get("mass_kg", 9.11e-31))
    hbar = 1.054571817e-34
    ev_j = 1.602176634e-19
    kappa = math.sqrt(2.0 * mass_kg * (barrier_ev - energy_ev) * ev_j) / hbar if barrier_ev > energy_ev else 0.0
    n = 60
    points = []
    for i in range(n):
        l = l_max * i / (n - 1)
        t = math.exp(-2.0 * kappa * l * 1e-9)
        points.append({"width_nm": l, "transmission": t})
    return points, _series_meta("势垒宽度 (nm)", [{"key": "transmission", "label": "透射概率 T", "unit": "1"}])


def adapter_harmonic_oscillator(params: dict):
    """量子谐振子能级：En=(n+½)ħω，扫描能级。"""
    omega = float(params.get("angular_freq", 1e15))
    n_max = int(params.get("level_max", 10))
    hbar = 1.054571817e-34
    ev = 1.602176634e-19
    points = []
    for n in range(n_max + 1):
        energy = (n + 0.5) * hbar * omega / ev
        points.append({"level_n": n, "energy_eV": energy})
    return points, _series_meta("能级 n", [{"key": "energy_eV", "label": "能量 (eV)", "unit": "eV"}])


def adapter_wave_packet(params: dict):
    """高斯波包扩散：不同时刻的概率密度。"""
    x0 = float(params.get("initial_position", 0.0))
    sigma = float(params.get("initial_width", 1.0))
    times = [0.0, 2.0, 5.0, 10.0]
    n = 100
    points = []
    for i in range(n):
        x = -15.0 + 30.0 * i / (n - 1)
        row = {"x": x}
        for t in times:
            sig_t = sigma * math.sqrt(1.0 + t * t)
            row["t_%d" % int(t)] = math.exp(-((x - x0) ** 2) / (2.0 * sig_t * sig_t)) / (sig_t * math.sqrt(2.0 * math.pi))
        points.append(row)
    series = [{"key": "t_%d" % int(t), "label": "t=%.0f" % t, "unit": "1"} for t in times]
    return points, _series_meta("位置 x", series)


def adapter_harmonic_wavefunction(params: dict):
    """谐振子波函数概率密度 |ψn|²（n=0~3）。"""
    n = 100
    points = []
    for i in range(n):
        x = -4.0 + 8.0 * i / (n - 1)
        e = math.exp(-x * x / 2.0) / math.sqrt(math.sqrt(math.pi))
        psi0 = e
        psi1 = math.sqrt(2.0) * x * e
        psi2 = (2.0 * x * x - 1.0) / math.sqrt(2.0) * e
        psi3 = (2.0 * x * x * x - 3.0 * x) / math.sqrt(3.0) * e
        points.append({"x": x, "n0": psi0 ** 2, "n1": psi1 ** 2, "n2": psi2 ** 2, "n3": psi3 ** 2})
    return points, _series_meta("x", [
        {"key": "n0", "label": "n=0", "unit": "1"},
        {"key": "n1", "label": "n=1", "unit": "1"},
        {"key": "n2", "label": "n=2", "unit": "1"},
        {"key": "n3", "label": "n=3", "unit": "1"},
    ])


def adapter_hydrogen_wavefunction(params: dict):
    """氢原子径向概率密度：1s/2s/2p。"""
    n = 100
    points = []
    for i in range(n):
        r = 15.0 * i / (n - 1)
        r1s = 2.0 * math.exp(-r) * r
        r2s = (1.0 / math.sqrt(2.0)) * (1.0 - r / 2.0) * math.exp(-r / 2.0) * r
        r2p = (1.0 / math.sqrt(24.0)) * r * math.exp(-r / 2.0) * r
        points.append({"r": r, "p_1s": r1s ** 2, "p_2s": r2s ** 2, "p_2p": r2p ** 2})
    return points, _series_meta("半径 r (a₀)", [
        {"key": "p_1s", "label": "1s 轨道", "unit": "1"},
        {"key": "p_2s", "label": "2s 轨道", "unit": "1"},
        {"key": "p_2p", "label": "2p 轨道", "unit": "1"},
    ])


def adapter_rabi_oscillation(params: dict):
    """拉比振荡：P_up=cos²(Ωt/2)，时间演化。"""
    rabi_freq = float(params.get("rabi_frequency", 1.0))
    seconds = float(params.get("seconds", 12.0))
    n = 100
    points = []
    for i in range(n):
        t = seconds * i / (n - 1)
        p_up = math.cos(rabi_freq * t / 2.0) ** 2
        p_down = 1.0 - p_up
        points.append({"t": t, "p_up": p_up, "p_down": p_down})
    return points, _series_meta("时间", [
        {"key": "p_up", "label": "处于 |↑⟩ 概率", "unit": "1"},
        {"key": "p_down", "label": "处于 |↓⟩ 概率", "unit": "1"},
    ])


def adapter_bell_correlation(params: dict):
    """贝尔关联：E(θ)=-cosθ，扫描测量夹角。"""
    n = 90
    points = []
    for i in range(n):
        theta = math.pi * i / (n - 1)
        e = -math.cos(theta)
        points.append({"angle_deg": math.degrees(theta), "correlation": e})
    return points, _series_meta("测量夹角 θ (度)", [{"key": "correlation", "label": "关联 E(θ)", "unit": "1"}])


def adapter_fermi_dirac(params: dict):
    """费米-狄拉克分布：f=1/(e^((E-μ)/kT)+1)，扫描能量（两个温度）。"""
    mu = float(params.get("chemical_potential_eV", 2.0))
    e_min = float(params.get("energy_min_eV", 0.0))
    e_max = float(params.get("energy_max_eV", 4.0))
    temps = [300.0, 1000.0]
    kb = 8.617333262145e-5
    n = 100
    points = []
    for i in range(n):
        e = e_min + (e_max - e_min) * i / (n - 1)
        row = {"energy_eV": e}
        for t in temps:
            row["T_%d" % int(t)] = 1.0 / (math.exp((e - mu) / (kb * t)) + 1.0)
        points.append(row)
    return points, _series_meta("能量 (eV)", [
        {"key": "T_300", "label": "T=300K", "unit": "1"},
        {"key": "T_1000", "label": "T=1000K", "unit": "1"},
    ])


def adapter_bose_einstein(params: dict):
    """玻色-爱因斯坦分布：f=1/(e^(E/kT)-1)，扫描能量。"""
    temp_k = float(params.get("temperature_K", 300.0))
    e_min = float(params.get("energy_min_eV", 0.001))
    e_max = float(params.get("energy_max_eV", 0.5))
    kb = 8.617333262145e-5
    n = 100
    points = []
    for i in range(n):
        e = e_min + (e_max - e_min) * i / (n - 1)
        f = 1.0 / (math.exp(e / (kb * temp_k)) - 1.0)
        points.append({"energy_eV": e, "occupancy": f})
    return points, _series_meta("能量 (eV)", [{"key": "occupancy", "label": "平均占据数", "unit": "1"}])


def adapter_compton_scattering(params: dict):
    """康普顿散射：Δλ=h(1-cosθ)/(mec)，扫描散射角。"""
    n = 90
    h = 6.62607015e-34
    me = 9.1093837015e-31
    c = 299792458.0
    compton = h / (me * c)
    points = []
    for i in range(n):
        theta = math.pi * i / (n - 1)
        dlam = compton * (1.0 - math.cos(theta))
        points.append({"angle_deg": math.degrees(theta), "wavelength_shift_pm": dlam * 1e12})
    return points, _series_meta("散射角 (度)", [{"key": "wavelength_shift_pm", "label": "波长偏移 (pm)", "unit": "pm"}])


def adapter_zeeman_effect(params: dict):
    """塞曼效应：ΔE=m·μB·B，扫描磁场。"""
    b_max = float(params.get("magnetic_field_max_T", 10.0))
    bohr = 5.7883817982e-5
    n = 60
    points = []
    for i in range(n):
        b = b_max * i / (n - 1)
        de = bohr * b * 1000.0
        points.append({"magnetic_field_T": b, "energy_split_meV": de})
    return points, _series_meta("磁场 (T)", [{"key": "energy_split_meV", "label": "能级劈裂 (meV)", "unit": "meV"}])


def adapter_photon_number_density(params: dict):
    """光子数密度：n∝T³，扫描温度。"""
    t_min = float(params.get("temp_min_K", 100.0))
    t_max = float(params.get("temp_max_K", 5000.0))
    const = 2.029e7
    n = 60
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        density = const * (t ** 3)
        points.append({"temp_K": t, "photon_density": density})
    return points, _series_meta("温度 (K)", [{"key": "photon_density", "label": "光子数密度 (个/m³)", "unit": "个/m³"}])


# ---------------------------------------------------------------- 第十七轮扩充：社会科学·人口迁移

def adapter_gravity_model(params: dict):
    """引力模型：Tij=k·Pi·Pj/d²，扫描两地距离。"""
    pop_i = float(params.get("population_i", 1000000.0))
    pop_j = float(params.get("population_j", 500000.0))
    k = float(params.get("gravity_constant", 1e-6))
    d_min = float(params.get("distance_min_km", 50.0))
    d_max = float(params.get("distance_max_km", 1000.0))
    n = 60
    points = []
    for i in range(n):
        d = d_min + (d_max - d_min) * i / (n - 1)
        flow = k * pop_i * pop_j / (d * d)
        points.append({"distance_km": d, "migration_flow": flow})
    return points, _series_meta("两地距离 (km)", [{"key": "migration_flow", "label": "迁移流 Tij (人/年)", "unit": "人/年"}])


def adapter_push_pull_factors(params: dict):
    """推拉因素：净迁移率随收入差距增大。"""
    wage_gap_max = float(params.get("wage_gap_max", 5.0))
    elasticity = float(params.get("elasticity", 0.8))
    base_rate = float(params.get("base_rate", 0.5))
    n = 60
    points = []
    for i in range(n):
        gap = wage_gap_max * i / (n - 1)
        rate = base_rate * (gap ** elasticity)
        points.append({"wage_gap": gap, "migration_rate": rate})
    return points, _series_meta("收入差距（倍）", [{"key": "migration_rate", "label": "净迁移率 (%)", "unit": "%"}])


def adapter_urbanization_curve(params: dict):
    """城市化 S 曲线：U(t)=Umax/(1+e^(-k(t-t0)))，扫描年份。"""
    u_max = float(params.get("urbanization_max", 80.0))
    k = float(params.get("rate", 0.05))
    t0 = float(params.get("midpoint_year", 2000.0))
    years = float(params.get("years", 100.0))
    n = 80
    points = []
    for i in range(n):
        t = t0 - years / 2.0 + years * i / (n - 1)
        u = u_max / (1.0 + math.exp(-k * (t - t0)))
        points.append({"year": t, "urbanization_percent": u})
    return points, _series_meta("年份", [{"key": "urbanization_percent", "label": "城市化率 (%)", "unit": "%"}])


def adapter_rural_urban_migration(params: dict):
    """城乡两池迁移：农村人口向城市转移，时间演化。"""
    migration_rate = float(params.get("migration_rate", 0.03))
    rural0 = float(params.get("rural_initial", 800.0))
    urban0 = float(params.get("urban_initial", 200.0))
    years = float(params.get("years", 50.0))
    dt = 0.1
    n = int(years / dt)
    rural, urban = rural0, urban0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 5 == 0:
            points.append({"year": round(t, 1), "rural": rural, "urban": urban})
        flow = migration_rate * rural
        rural -= flow * dt
        urban += flow * dt
    return points, _series_meta("年份", [
        {"key": "rural", "label": "农村人口", "unit": "万人"},
        {"key": "urban", "label": "城市人口", "unit": "万人"},
    ])


def adapter_migration_network(params: dict):
    """多城市迁移网络：引力流驱动的 5 城人口再分布，时间演化。"""
    rng = random.Random(35)
    pops = [1000.0, 600.0, 400.0, 250.0, 150.0]
    dist = [[0, 100, 250, 400, 600],
            [100, 0, 200, 350, 550],
            [250, 200, 0, 150, 400],
            [400, 350, 150, 0, 300],
            [600, 550, 400, 300, 0]]
    k = float(params.get("flow_constant", 0.02))
    years = float(params.get("years", 30.0))
    dt = 0.1
    n = int(years / dt)
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 10 == 0:
            row = {"year": round(t, 1)}
            for c in range(5):
                row["city_%d" % (c + 1)] = pops[c]
            points.append(row)
        flows = [0.0] * 5
        for a in range(5):
            for b in range(5):
                if a != b:
                    flow = k * pops[a] * pops[b] / (dist[a][b] ** 2 + 1.0)
                    flows[a] -= flow
                    flows[b] += flow
        for c in range(5):
            pops[c] = max(1.0, pops[c] + flows[c] * dt)
    series = [{"key": "city_%d" % (c + 1), "label": "城市 %d (万人)" % (c + 1), "unit": "万人"} for c in range(5)]
    return points, _series_meta("年份", series)


def adapter_distance_decay(params: dict):
    """距离衰减：迁移概率随距离指数下降。"""
    decay = float(params.get("decay_coefficient", 0.003))
    d_max = float(params.get("distance_max_km", 2000.0))
    n = 60
    points = []
    for i in range(n):
        d = d_max * i / (n - 1)
        prob = math.exp(-decay * d)
        points.append({"distance_km": d, "migration_probability": prob})
    return points, _series_meta("距离 (km)", [{"key": "migration_probability", "label": "迁移概率", "unit": "1"}])


def adapter_chain_migration(params: dict):
    """链式迁移：社会网络效应加速累计迁移。"""
    initial_rate = float(params.get("initial_rate", 0.02))
    network_effect = float(params.get("network_effect", 0.5))
    years = float(params.get("years", 30.0))
    dt = 0.1
    n = int(years / dt)
    migrants = 0.0
    home = 100.0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 5 == 0:
            points.append({"year": round(t, 1), "cumulative_migrants": migrants})
        rate = initial_rate * (1.0 + network_effect * migrants / 100.0)
        flow = rate * home
        migrants += flow * dt
    return points, _series_meta("年份", [{"key": "cumulative_migrants", "label": "累计迁移人数", "unit": "万人"}])


def adapter_brain_drain(params: dict):
    """人才外流：高技能移民率随国内外工资差增大。"""
    wage_gap_max = float(params.get("wage_gap_max", 8.0))
    emigration_max = float(params.get("emigration_max", 30.0))
    steepness = float(params.get("steepness", 1.5))
    n = 60
    points = []
    for i in range(n):
        gap = wage_gap_max * i / (n - 1)
        rate = emigration_max * (1.0 - math.exp(-steepness * gap))
        points.append({"wage_gap": gap, "emigration_rate": rate})
    return points, _series_meta("国内外工资差（倍）", [{"key": "emigration_rate", "label": "高技能移民率 (%)", "unit": "%"}])


def adapter_refugee_movement(params: dict):
    """难民流动：危机严重度→跨境难民规模（引力+推力）。"""
    crisis_min = float(params.get("crisis_min", 1.0))
    crisis_max = float(params.get("crisis_max", 10.0))
    pop_origin = float(params.get("origin_population", 10.0))
    n = 50
    points = []
    for i in range(n):
        severity = crisis_min + (crisis_max - crisis_min) * i / (n - 1)
        flow = pop_origin * 0.05 * (severity ** 1.8)
        points.append({"crisis_severity": severity, "refugee_flow": flow})
    return points, _series_meta("危机严重度（1-10）", [{"key": "refugee_flow", "label": "难民流 (万人/年)", "unit": "万人/年"}])


def adapter_interprovincial_migration(params: dict):
    """省际迁移：净迁入率与人均 GDP 的关系。"""
    gdp_min = float(params.get("gdp_min", 20.0))
    gdp_max = float(params.get("gdp_max", 120.0))
    coefficient = float(params.get("coefficient", 0.15))
    intercept = float(params.get("intercept", -3.0))
    n = 60
    points = []
    for i in range(n):
        gdp = gdp_min + (gdp_max - gdp_min) * i / (n - 1)
        rate = coefficient * gdp + intercept
        points.append({"gdp_per_capita": gdp, "net_migration_rate": rate})
    return points, _series_meta("人均 GDP (千元)", [{"key": "net_migration_rate", "label": "净迁入率 (‰)", "unit": "‰"}])


def adapter_age_migration_profile(params: dict):
    """年龄迁移率剖面（Rogers 模型）：儿童峰+青年峰+退休峰。"""
    n = 80
    points = []
    for i in range(n):
        age = 80.0 * i / (n - 1)
        rate = (0.5 * math.exp(-0.1 * age) +
                2.5 * math.exp(-0.35 * (age - 22.0) ** 2) +
                0.4 * math.exp(-0.02 * (age - 65.0) ** 2))
        points.append({"age": age, "migration_rate": rate})
    return points, _series_meta("年龄", [{"key": "migration_rate", "label": "迁移率 (%)", "unit": "%"}])


def adapter_step_migration(params: dict):
    """阶梯迁移：从村→镇→市→省会的逐级分布。"""
    n = 80
    points = []
    total = 100.0
    for i in range(n):
        step = 3.0 * i / (n - 1)
        share = total * math.exp(-step)
        points.append({"step": step, "migrants": share})
    return points, _series_meta("迁移阶梯（村→省会）", [{"key": "migrants", "label": "迁移人数", "unit": "万人"}])


def adapter_diaspora_growth(params: dict):
    """侨民增长：logistic 增长，扫描年份。"""
    carrying = float(params.get("carrying_capacity", 50.0))
    growth = float(params.get("growth_rate", 0.15))
    initial = float(params.get("initial_diaspora", 1.0))
    years = float(params.get("years", 50.0))
    dt = 0.1
    n = int(years / dt)
    pop = initial
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 5 == 0:
            points.append({"year": round(t, 1), "diaspora": pop})
        pop += growth * pop * (1.0 - pop / carrying) * dt
    return points, _series_meta("年份", [{"key": "diaspora", "label": "海外侨民 (万人)", "unit": "万人"}])


def adapter_return_migration(params: dict):
    """回流迁移：在外时长→回流比例。"""
    years_max = float(params.get("years_abroad_max", 30.0))
    n = 60
    points = []
    for i in range(n):
        y = years_max * i / (n - 1)
        share = 0.7 * math.exp(-0.06 * y) + 0.1
        points.append({"years_abroad": y, "return_share": share})
    return points, _series_meta("在外时长 (年)", [{"key": "return_share", "label": "回流比例", "unit": "1"}])


def adapter_climate_migration(params: dict):
    """气候移民：海平面上升→移民规模。"""
    rise_min = float(params.get("rise_min_cm", 0.0))
    rise_max = float(params.get("rise_max_cm", 100.0))
    coastal_pop = float(params.get("coastal_population", 100.0))
    sensitivity = float(params.get("sensitivity", 0.8))
    n = 60
    points = []
    for i in range(n):
        rise = rise_min + (rise_max - rise_min) * i / (n - 1)
        migrants = coastal_pop * sensitivity * (rise / 100.0)
        points.append({"sea_level_rise_cm": rise, "climate_migrants": migrants})
    return points, _series_meta("海平面上升 (cm)", [{"key": "climate_migrants", "label": "气候移民 (万人)", "unit": "万人"}])


def adapter_assimilation_model(params: dict):
    """移民融入：融入指数随时间趋向 1。"""
    rate = float(params.get("assimilation_rate", 0.1))
    years = float(params.get("years", 40.0))
    dt = 0.1
    n = int(years / dt)
    points = []
    index = 0.0
    for i in range(n + 1):
        t = i * dt
        if i % 5 == 0:
            points.append({"year": round(t, 1), "integration_index": index})
        index += rate * (1.0 - index) * dt
    return points, _series_meta("年份", [{"key": "integration_index", "label": "融入指数", "unit": "1"}])


# ---------------------------------------------------------------- 第十八轮扩充：博弈论

def adapter_prisoners_dilemma(params: dict):
    """囚徒困境：背叛诱惑 T 变化时双方收益。"""
    t_min = float(params.get("temptation_min", 1.0))
    t_max = float(params.get("temptation_max", 5.0))
    r = float(params.get("reward", 3.0))
    p = float(params.get("punishment", 1.0))
    n = 60
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        both_coop = r
        both_defect = p
        one_defects = t
        suckers = 0.0
        nash_gap = t - r
        points.append({"temptation": t, "mutual_cooperation": both_coop, "mutual_defection": both_defect, "nash_incentive_gap": nash_gap})
    return points, _series_meta("背叛诱惑 T", [
        {"key": "mutual_cooperation", "label": "双方合作收益 R", "unit": "1"},
        {"key": "mutual_defection", "label": "双方背叛收益 P", "unit": "1"},
        {"key": "nash_incentive_gap", "label": "背叛激励 (T-R)", "unit": "1"},
    ])


def adapter_mixed_strategy(params: dict):
    """混合策略纳什均衡：2×2 博弈均衡概率随收益参数变化。"""
    a = float(params.get("payoff_a", 4.0))
    param_min = float(params.get("param_min", 0.0))
    param_max = float(params.get("param_max", 8.0))
    n = 60
    points = []
    for i in range(n):
        x = param_min + (param_max - param_min) * i / (n - 1)
        p1 = max(0.0, min(1.0, (x - 1.0) / (a + x - 2.0))) if (a + x - 2.0) != 0 else 0.5
        points.append({"parameter_x": x, "p1_probability": p1, "p2_probability": 1.0 - p1})
    return points, _series_meta("收益参数 x", [
        {"key": "p1_probability", "label": "玩家1选择概率 p", "unit": "1"},
        {"key": "p2_probability", "label": "玩家2选择概率 1-p", "unit": "1"},
    ])


def adapter_chicken_game(params: dict):
    """斗鸡博弈：示弱收益变化时的均衡。"""
    s_min = float(params.get("swerve_payoff_min", 0.0))
    s_max = float(params.get("swerve_payoff_max", 6.0))
    crash = float(params.get("crash_payoff", -10.0))
    win = float(params.get("win_payoff", 8.0))
    n = 60
    points = []
    for i in range(n):
        s = s_min + (s_max - s_min) * i / (n - 1)
        both_swerve = s
        one_swerves = s if s > 0 else s
        points.append({"swerve_payoff": s, "both_swerve": both_swerve, "crash": crash, "win": win})
    return points, _series_meta("示弱收益 S", [
        {"key": "both_swerve", "label": "双方示弱收益", "unit": "1"},
        {"key": "crash", "label": "双方强硬（撞车）", "unit": "1"},
        {"key": "win", "label": "单方强硬收益", "unit": "1"},
    ])


def adapter_stag_hunt(params: dict):
    """猎鹿博弈：合作风险参数变化。"""
    risk_min = float(params.get("risk_min", 1.0))
    risk_max = float(params.get("risk_max", 7.0))
    stag = float(params.get("stag_payoff", 8.0))
    hare = float(params.get("hare_payoff", 3.0))
    n = 60
    points = []
    for i in range(n):
        risk = risk_min + (risk_max - risk_min) * i / (n - 1)
        defect_gain = hare
        coop_with_defector = 0.0
        safe_hare = hare
        risky_stag = stag if risk < stag else stag - risk
        points.append({"risk": risk, "stag_hunt": risky_stag, "safe_hare": safe_hare, "defect_gain": defect_gain})
    return points, _series_meta("风险参数 r", [
        {"key": "stag_hunt", "label": "共同猎鹿收益", "unit": "1"},
        {"key": "safe_hare", "label": "独自抓兔收益", "unit": "1"},
        {"key": "defect_gain", "label": "背叛收益", "unit": "1"},
    ])


def adapter_battle_of_sexes(params: dict):
    """性别战：协调偏好冲突。"""
    a = float(params.get("payoff_a", 6.0))
    b = float(params.get("payoff_b", 4.0))
    param_min = float(params.get("param_min", 0.0))
    param_max = float(params.get("param_max", 10.0))
    n = 60
    points = []
    for i in range(n):
        x = param_min + (param_max - param_min) * i / (n - 1)
        coord_a = x
        coord_b = a + b - x if x <= a + b else b
        mismatch = 0.0
        points.append({"param_x": x, "coord_a": coord_a, "coord_b": coord_b, "mismatch": mismatch})
    return points, _series_meta("参数 x", [
        {"key": "coord_a", "label": "协调 A 收益", "unit": "1"},
        {"key": "coord_b", "label": "协调 B 收益", "unit": "1"},
        {"key": "mismatch", "label": "未协调收益", "unit": "1"},
    ])


def adapter_ultimatum_game(params: dict):
    """最后通牒博弈：回应者接受阈值变化时提议者最优分配。"""
    threshold_min = float(params.get("threshold_min", 0.0))
    threshold_max = float(params.get("threshold_max", 0.5))
    total = float(params.get("total_amount", 100.0))
    n = 60
    points = []
    for i in range(n):
        th = threshold_min + (threshold_max - threshold_min) * i / (n - 1)
        optimal_offer = th * total
        proposer_keep = total - optimal_offer
        points.append({"threshold": th, "optimal_offer": optimal_offer, "proposer_keep": proposer_keep})
    return points, _series_meta("接受阈值 t", [
        {"key": "optimal_offer", "label": "最优出价", "unit": "元"},
        {"key": "proposer_keep", "label": "提议者所得", "unit": "元"},
    ])


def adapter_dictator_game(params: dict):
    """独裁者博弈：利他系数→捐赠比例。"""
    altruism_min = float(params.get("altruism_min", 0.0))
    altruism_max = float(params.get("altruism_max", 1.0))
    n = 60
    points = []
    for i in range(n):
        alpha = altruism_min + (altruism_max - altruism_min) * i / (n - 1)
        donation = alpha / (1.0 + alpha)
        points.append({"altruism": alpha, "donation_share": donation})
    return points, _series_meta("利他系数 α", [{"key": "donation_share", "label": "捐赠比例", "unit": "1"}])


def adapter_public_goods_game(params: dict):
    """公共品博弈：边际回报率→合作均衡。"""
    m_min = float(params.get("multiplier_min", 0.1))
    m_max = float(params.get("multiplier_max", 2.0))
    group_size = float(params.get("group_size", 4.0))
    n = 60
    points = []
    for i in range(n):
        m = m_min + (m_max - m_min) * i / (n - 1)
        per_capita_return = m / group_size
        points.append({"multiplier": m, "per_capita_return": per_capita_return, "cooperation_incentive": per_capita_return - 1.0})
    return points, _series_meta("公共品倍率 m", [
        {"key": "per_capita_return", "label": "人均回报", "unit": "1"},
        {"key": "cooperation_incentive", "label": "合作激励", "unit": "1"},
    ])


def adapter_iterated_pd(params: dict):
    """重复囚徒困境：针锋相对 vs 总是背叛 vs 总是合作。"""
    rounds = int(params.get("rounds", 50))
    t = float(params.get("temptation", 5.0))
    r = float(params.get("reward", 3.0))
    p = float(params.get("punishment", 1.0))
    s = float(params.get("sucker", 0.0))
    points = []
    scores = {"TFT": 0.0, "ALLD": 0.0, "ALLC": 0.0}
    tft_prev = "C"
    for rd in range(1, rounds + 1):
        # TFT vs ALLD
        alld_move = "D"
        if rd == 1:
            tft_move = "C"
        else:
            tft_move = tft_prev
        scores["TFT"] += r if (tft_move == "C" and alld_move == "C") else (s if tft_move == "C" else p)
        scores["ALLD"] += t if tft_move == "C" else p
        tft_prev = alld_move
        # ALLC vs ALLD
        scores["ALLC"] += s
        scores["ALLD"] += t
        if rd % 5 == 0:
            points.append({"round": rd, "TFT": scores["TFT"] / rd, "ALLD": scores["ALLD"] / (2.0 * rd), "ALLC": scores["ALLC"] / rd})
    return points, _series_meta("轮数", [
        {"key": "TFT", "label": "针锋相对平均收益", "unit": "1"},
        {"key": "ALLD", "label": "总是背叛平均收益", "unit": "1"},
        {"key": "ALLC", "label": "总是合作平均收益", "unit": "1"},
    ])


def adapter_replicator_dynamics(params: dict):
    """复制者动力学：合作者比例演化。"""
    benefit = float(params.get("benefit", 4.0))
    cost = float(params.get("cooperation_cost", 1.0))
    x0 = float(params.get("initial_cooperators", 0.3))
    seconds = float(params.get("time", 50.0))
    dt = 0.05
    n = int(seconds / dt)
    x = x0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 4 == 0:
            points.append({"t": round(t, 1), "cooperator_fraction": x})
        payoff_c = benefit * x - cost
        payoff_d = benefit * x
        avg = x * payoff_c + (1.0 - x) * payoff_d
        x += x * (payoff_c - avg) * dt
        x = max(0.0, min(1.0, x))
    return points, _series_meta("时间", [{"key": "cooperator_fraction", "label": "合作者比例 x", "unit": "1"}])


def adapter_hawk_dove(params: dict):
    """鹰鸽博弈：混合均衡鹰比例随成本收益比变化。"""
    v = float(params.get("resource_value", 50.0))
    c_min = float(params.get("cost_min", 10.0))
    c_max = float(params.get("cost_max", 200.0))
    n = 60
    points = []
    for i in range(n):
        c = c_min + (c_max - c_min) * i / (n - 1)
        p_hawk = v / c if c > v else 1.0
        p_hawk = max(0.0, min(1.0, p_hawk))
        points.append({"cost": c, "hawk_fraction": p_hawk, "dove_fraction": 1.0 - p_hawk})
    return points, _series_meta("冲突成本 C", [
        {"key": "hawk_fraction", "label": "鹰策略比例", "unit": "1"},
        {"key": "dove_fraction", "label": "鸽策略比例", "unit": "1"},
    ])


def adapter_coordination_network(params: dict):
    """网络协调博弈：最佳反应动力学下 A 策略占比演化。"""
    threshold = float(params.get("coordination_threshold", 0.5))
    benefit = float(params.get("benefit", 2.0))
    x0 = float(params.get("initial_a", 0.4))
    seconds = float(params.get("time", 30.0))
    dt = 0.05
    n = int(seconds / dt)
    x = x0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 4 == 0:
            points.append({"t": round(t, 1), "a_fraction": x, "b_fraction": 1.0 - x})
        payoff_a = benefit * x
        payoff_b = benefit * (1.0 - x) * (1.0 - threshold) + benefit * x * threshold
        if payoff_a > payoff_b:
            x += 0.3 * (1.0 - x) * dt
        else:
            x -= 0.3 * x * dt
        x = max(0.0, min(1.0, x))
    return points, _series_meta("时间", [
        {"key": "a_fraction", "label": "策略 A 占比", "unit": "1"},
        {"key": "b_fraction", "label": "策略 B 占比", "unit": "1"},
    ])


def adapter_auction_first_price(params: dict):
    """首价密封拍卖：最优出价随竞拍者数量变化。"""
    value = float(params.get("private_value", 100.0))
    n_min = int(params.get("bidders_min", 2))
    n_max = int(params.get("bidders_max", 20))
    points = []
    for n in range(n_min, n_max + 1):
        optimal_bid = value * (n - 1) / n
        points.append({"bidders": n, "optimal_bid": optimal_bid})
    return points, _series_meta("竞拍者数 n", [{"key": "optimal_bid", "label": "最优出价", "unit": "元"}])


def adapter_auction_second_price(params: dict):
    """次价拍卖：真实报价为占优策略，期望成交价随人数变化。"""
    value = float(params.get("private_value", 100.0))
    n_min = int(params.get("bidders_min", 2))
    n_max = int(params.get("bidders_max", 20))
    points = []
    for n in range(n_min, n_max + 1):
        expected_price = value * (n - 1) / (n + 1)
        points.append({"bidders": n, "expected_price": expected_price})
    return points, _series_meta("竞拍者数 n", [{"key": "expected_price", "label": "期望成交价", "unit": "元"}])


def adapter_signaling_game(params: dict):
    """信号博弈（教育信号）：分离均衡阈值随教育成本变化。"""
    high_type = float(params.get("high_productivity", 100.0))
    low_type = float(params.get("low_productivity", 40.0))
    cost_low_min = float(params.get("cost_low_min", 10.0))
    cost_low_max = float(params.get("cost_low_max", 80.0))
    n = 60
    points = []
    for i in range(n):
        c_low = cost_low_min + (cost_low_max - cost_low_min) * i / (n - 1)
        sep_threshold = (high_type - low_type) / c_low if c_low > 0 else 1e9
        points.append({"education_cost_low": c_low, "separating_threshold": sep_threshold})
    return points, _series_meta("低能力者教育成本", [{"key": "separating_threshold", "label": "分离均衡教育阈值", "unit": "年"}])


# ---------------------------------------------------------------- 第十九轮扩充：经济学

def adapter_supply_demand(params: dict):
    """供需均衡：需求与供给曲线交点，扫描价格。"""
    demand_intercept = float(params.get("demand_intercept", 100.0))
    demand_slope = float(params.get("demand_slope", 2.0))
    supply_intercept = float(params.get("supply_intercept", 0.0))
    supply_slope = float(params.get("supply_slope", 3.0))
    p_max = float(params.get("price_max", 40.0))
    n = 60
    points = []
    for i in range(n):
        p = p_max * i / (n - 1)
        demand = max(0.0, demand_intercept - demand_slope * p)
        supply = max(0.0, supply_intercept + supply_slope * p)
        points.append({"price": p, "demand": demand, "supply": supply})
    p_eq = (demand_intercept - supply_intercept) / (demand_slope + supply_slope)
    q_eq = demand_intercept - demand_slope * p_eq
    return points, _series_meta("价格 P", [
        {"key": "demand", "label": "需求量 D", "unit": "件"},
        {"key": "supply", "label": "供给量 S", "unit": "件"},
    ], extra={"equilibrium_price": round(p_eq, 2), "equilibrium_quantity": round(q_eq, 2)})


def adapter_price_elasticity(params: dict):
    """价格弹性：不同弹性的需求曲线。"""
    p_max = float(params.get("price_max", 50.0))
    q0 = float(params.get("base_quantity", 100.0))
    n = 60
    points = []
    for i in range(n):
        p = p_max * i / (n - 1)
        elastic = q0 * math.exp(-p / 10.0)
        inelastic = q0 * (1.0 - p / p_max * 0.6)
        points.append({"price": p, "elastic_demand": elastic, "inelastic_demand": inelastic})
    return points, _series_meta("价格 P", [
        {"key": "elastic_demand", "label": "富有弹性需求", "unit": "件"},
        {"key": "inelastic_demand", "label": "缺乏弹性需求", "unit": "件"},
    ])


def adapter_cobweb_model(params: dict):
    """蛛网模型：价格围绕均衡振荡，时间演化。"""
    demand_intercept = float(params.get("demand_intercept", 80.0))
    supply_slope = float(params.get("supply_slope", 2.5))
    demand_slope = float(params.get("demand_slope", 1.0))
    price0 = float(params.get("initial_price", 60.0))
    periods = int(params.get("periods", 30))
    price = price0
    points = []
    for t in range(periods + 1):
        points.append({"period": t, "price": price})
        quantity = max(0.0, supply_slope * price)
        price = (demand_intercept - quantity) / demand_slope
    return points, _series_meta("时期", [{"key": "price", "label": "市场价格", "unit": "元"}])


def adapter_solow_growth(params: dict):
    """索洛增长模型：资本积累与稳态，时间演化。"""
    savings = float(params.get("savings_rate", 0.3))
    alpha = float(params.get("capital_share", 0.33))
    depreciation = float(params.get("depreciation", 0.1))
    k0 = float(params.get("initial_capital", 1.0))
    years = float(params.get("years", 100.0))
    dt = 0.1
    n = int(years / dt)
    k = k0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 10 == 0:
            points.append({"year": round(t, 1), "capital_per_worker": k, "output_per_worker": k ** alpha})
        k += (savings * (k ** alpha) - depreciation * k) * dt
    k_ss = (savings / depreciation) ** (1.0 / (1.0 - alpha))
    return points, _series_meta("年份", [
        {"key": "capital_per_worker", "label": "人均资本 k", "unit": "1"},
        {"key": "output_per_worker", "label": "人均产出 y", "unit": "1"},
    ], extra={"steady_state_k": round(k_ss, 3)})


def adapter_keynesian_multiplier(params: dict):
    """凯恩斯乘数：ΔY=ΔG/(1-MPC)，扫描边际消费倾向。"""
    mpc_min = float(params.get("mpc_min", 0.1))
    mpc_max = float(params.get("mpc_max", 0.95))
    gov_spending = float(params.get("gov_spending", 100.0))
    n = 60
    points = []
    for i in range(n):
        mpc = mpc_min + (mpc_max - mpc_min) * i / (n - 1)
        multiplier = 1.0 / (1.0 - mpc)
        dy = multiplier * gov_spending
        points.append({"mpc": mpc, "multiplier": multiplier, "income_change": dy})
    return points, _series_meta("边际消费倾向 MPC", [
        {"key": "multiplier", "label": "乘数 k", "unit": "1"},
        {"key": "income_change", "label": "收入增量 ΔY", "unit": "亿元"},
    ])


def adapter_is_curve(params: dict):
    """IS 曲线：利率→均衡产出。"""
    autonomous = float(params.get("autonomous_spending", 200.0))
    multiplier = float(params.get("multiplier", 2.5))
    sensitivity = float(params.get("interest_sensitivity", 20.0))
    r_max = float(params.get("rate_max", 10.0))
    n = 60
    points = []
    for i in range(n):
        r = r_max * i / (n - 1)
        y = multiplier * (autonomous - sensitivity * r)
        points.append({"interest_rate": r, "output": y})
    return points, _series_meta("利率 r (%)", [{"key": "output", "label": "均衡产出 Y", "unit": "亿元"}])


def adapter_phillips_curve(params: dict):
    """菲利普斯曲线：通胀与失业率的权衡。"""
    expected_inflation = float(params.get("expected_inflation", 2.0))
    natural_rate = float(params.get("natural_unemployment", 5.0))
    coefficient = float(params.get("coefficient", 0.5))
    u_min = float(params.get("unemployment_min", 1.0))
    u_max = float(params.get("unemployment_max", 12.0))
    n = 60
    points = []
    for i in range(n):
        u = u_min + (u_max - u_min) * i / (n - 1)
        inflation = expected_inflation - coefficient * (u - natural_rate)
        points.append({"unemployment": u, "inflation": inflation})
    return points, _series_meta("失业率 (%)", [{"key": "inflation", "label": "通胀率 (%)", "unit": "%"}])


def adapter_okun_law(params: dict):
    """奥肯定律：产出缺口与失业率偏离自然率的关系 u=u*-gap/β。"""
    coefficient = float(params.get("okun_coefficient", 2.0))
    natural_rate = float(params.get("natural_unemployment", 5.0))
    gdp_gap_min = float(params.get("gdp_gap_min", -8.0))
    gdp_gap_max = float(params.get("gdp_gap_max", 8.0))
    n = 60
    points = []
    for i in range(n):
        gap = gdp_gap_min + (gdp_gap_max - gdp_gap_min) * i / (n - 1)
        unemployment = natural_rate - gap / coefficient
        points.append({"gdp_gap": gap, "unemployment": unemployment})
    return points, _series_meta("GDP 缺口 (%)", [{"key": "unemployment", "label": "失业率 (%)", "unit": "%"}])


def adapter_utility_maximization(params: dict):
    """效用最大化（柯布-道格拉斯）：最优消费组合随价格变化。"""
    income = float(params.get("income", 100.0))
    alpha = float(params.get("alpha", 0.4))
    px_min = float(params.get("price_x_min", 1.0))
    px_max = float(params.get("price_x_max", 10.0))
    py = float(params.get("price_y", 2.0))
    n = 60
    points = []
    for i in range(n):
        px = px_min + (px_max - px_min) * i / (n - 1)
        x = alpha * income / px
        y = (1.0 - alpha) * income / py
        points.append({"price_x": px, "optimal_x": x, "optimal_y": y})
    return points, _series_meta("商品 X 价格", [
        {"key": "optimal_x", "label": "最优 X 消费量", "unit": "件"},
        {"key": "optimal_y", "label": "最优 Y 消费量", "unit": "件"},
    ])


def adapter_indifference_curve(params: dict):
    """无差异曲线：U=x^a·y^(1-a)=常数。"""
    utility = float(params.get("utility_level", 50.0))
    alpha = float(params.get("alpha", 0.5))
    x_min = float(params.get("x_min", 1.0))
    x_max = float(params.get("x_max", 100.0))
    n = 60
    points = []
    for i in range(n):
        x = x_min + (x_max - x_min) * i / (n - 1)
        y = (utility / (x ** alpha)) ** (1.0 / (1.0 - alpha))
        points.append({"x": x, "y": y})
    return points, _series_meta("商品 X", [{"key": "y", "label": "商品 Y（无差异组合）", "unit": "件"}])


def adapter_lorenz_curve(params: dict):
    """洛伦兹曲线：收入分配不均度对比。"""
    gini_param = float(params.get("gini_param", 0.4))
    n = 60
    points = []
    for i in range(n):
        p = float(i) / (n - 1)
        equality = p
        unequal = p ** (1.0 + gini_param)
        points.append({"population_share": p, "perfect_equality": equality, "unequal": unequal})
    return points, _series_meta("人口累计比例", [
        {"key": "perfect_equality", "label": "完全平等线", "unit": "1"},
        {"key": "unequal", "label": "不均等分配", "unit": "1"},
    ])


def adapter_compound_interest(params: dict):
    """复利：A=P(1+r)^t，扫描年份。"""
    principal = float(params.get("principal", 10000.0))
    rate = float(params.get("annual_rate", 0.05))
    years = float(params.get("years", 30.0))
    n = 60
    points = []
    for i in range(n):
        t = years * i / (n - 1)
        amount = principal * (1.0 + rate) ** t
        points.append({"year": t, "amount": amount})
    return points, _series_meta("年份", [{"key": "amount", "label": "本息合计", "unit": "元"}])


def adapter_net_present_value(params: dict):
    """净现值：NPV 随折现率变化。"""
    cash_flow = float(params.get("annual_cash_flow", 1000.0))
    years = float(params.get("years", 10.0))
    initial = float(params.get("initial_investment", 5000.0))
    r_min = float(params.get("rate_min", 0.01))
    r_max = float(params.get("rate_max", 0.3))
    n = 60
    points = []
    for i in range(n):
        r = r_min + (r_max - r_min) * i / (n - 1)
        npv = -initial
        for t in range(1, int(years) + 1):
            npv += cash_flow / ((1.0 + r) ** t)
        points.append({"discount_rate": r, "npv": npv})
    return points, _series_meta("折现率 r", [{"key": "npv", "label": "净现值 NPV", "unit": "元"}])


def adapter_cost_curves(params: dict):
    """成本曲线：总成本/平均成本/边际成本随产量变化。"""
    fixed_cost = float(params.get("fixed_cost", 100.0))
    variable_coeff = float(params.get("variable_coefficient", 2.0))
    q_max = float(params.get("quantity_max", 50.0))
    n = 60
    points = []
    for i in range(n):
        q = 0.5 + (q_max - 0.5) * i / (n - 1)
        tc = fixed_cost + variable_coeff * q + 0.05 * q * q
        ac = tc / q
        mc = variable_coeff + 0.1 * q
        points.append({"quantity": q, "total_cost": tc, "average_cost": ac, "marginal_cost": mc})
    return points, _series_meta("产量 Q", [
        {"key": "total_cost", "label": "总成本 TC", "unit": "元"},
        {"key": "average_cost", "label": "平均成本 AC", "unit": "元"},
        {"key": "marginal_cost", "label": "边际成本 MC", "unit": "元"},
    ])


def adapter_monopoly_markup(params: dict):
    """垄断加成（勒纳指数）：L=1/|ε|，扫描需求弹性。"""
    eps_min = float(params.get("elasticity_min", 1.1))
    eps_max = float(params.get("elasticity_max", 10.0))
    n = 60
    points = []
    for i in range(n):
        eps = eps_min + (eps_max - eps_min) * i / (n - 1)
        lerner = 1.0 / eps
        points.append({"elasticity": eps, "markup_lerner": lerner})
    return points, _series_meta("需求弹性 |ε|", [{"key": "markup_lerner", "label": "勒纳指数 L", "unit": "1"}])


def adapter_pigou_tax(params: dict):
    """庇古税：最优税率等于边际外部损害。"""
    damage_min = float(params.get("damage_min", 1.0))
    damage_max = float(params.get("damage_max", 50.0))
    n = 60
    points = []
    for i in range(n):
        damage = damage_min + (damage_max - damage_min) * i / (n - 1)
        points.append({"marginal_damage": damage, "optimal_tax": damage})
    return points, _series_meta("边际外部损害", [{"key": "optimal_tax", "label": "最优庇古税", "unit": "元/单位"}])


def adapter_ppp_exchange(params: dict):
    """购买力平价：隐含汇率=国内价格/国外价格。"""
    foreign_price = float(params.get("foreign_price", 1.0))
    domestic_min = float(params.get("domestic_min", 1.0))
    domestic_max = float(params.get("domestic_max", 10.0))
    n = 60
    points = []
    for i in range(n):
        domestic = domestic_min + (domestic_max - domestic_min) * i / (n - 1)
        rate = domestic / foreign_price
        points.append({"domestic_price": domestic, "ppp_exchange_rate": rate})
    return points, _series_meta("国内价格水平", [{"key": "ppp_exchange_rate", "label": "PPP 隐含汇率", "unit": "本币/外币"}])


# ---------------------------------------------------------------- 第二十轮扩充：社会学

def adapter_opinion_dynamics(params: dict):
    """观点动力学（有界置信）：观点分布随交流收敛。"""
    rng = random.Random(50)
    n_agents = 100
    opinions = [rng.random() for _i in range(n_agents)]
    epsilon = float(params.get("confidence_bound", 0.3))
    rounds = int(params.get("rounds", 50))
    points = []
    for rd in range(rounds + 1):
        if rd % 5 == 0:
            variance = sum((o - 0.5) ** 2 for o in opinions) / n_agents
            points.append({"round": rd, "variance": variance})
        new_ops = []
        for o in opinions:
            peers = [p for p in opinions if abs(p - o) < epsilon]
            new_ops.append(sum(peers) / len(peers) if peers else o)
        opinions = new_ops
    return points, _series_meta("交流轮次", [{"key": "variance", "label": "观点分歧度", "unit": "1"}])


def adapter_threshold_contagion(params: dict):
    """阈值传染（Granovetter）：超过阈值的个体参与集体行为。"""
    rng = random.Random(51)
    n = 500
    thresholds = [rng.random() for _i in range(n)]
    steps = int(params.get("steps", 100))
    participating = 0
    points = []
    for t in range(steps + 1):
        if t % 5 == 0:
            points.append({"step": t, "participants": participating})
        frac = participating / n
        new = sum(1 for th in thresholds if th <= frac) - participating
        participating += max(0, new)
    return points, _series_meta("时间步", [{"key": "participants", "label": "参与人数", "unit": "人"}])


def adapter_diffusion_of_innovation(params: dict):
    """创新扩散（Bass 模型）：采纳者 S 曲线。"""
    innovators = float(params.get("innovator_rate", 0.03))
    imitators = float(params.get("imitator_rate", 0.38))
    population = float(params.get("population", 1000.0))
    years = float(params.get("years", 30.0))
    dt = 0.1
    n = int(years / dt)
    adopters = 0.0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 5 == 0:
            points.append({"year": round(t, 1), "cumulative_adopters": adopters})
        adoption = (innovators + imitators * adopters / population) * (population - adopters)
        adopters += adoption * dt
    return points, _series_meta("年份", [{"key": "cumulative_adopters", "label": "累计采纳者", "unit": "人"}])


def adapter_social_influence(params: dict):
    """社会从众：从众比例随群体规模增大。"""
    group_max = float(params.get("group_max", 15.0))
    conformity_max = float(params.get("conformity_max", 0.37))
    n = 60
    points = []
    for i in range(n):
        size = 1.0 + (group_max - 1.0) * i / (n - 1)
        conformity = conformity_max * (1.0 - math.exp(-0.4 * (size - 1.0)))
        points.append({"group_size": size, "conformity_rate": conformity})
    return points, _series_meta("群体规模", [{"key": "conformity_rate", "label": "从众比例", "unit": "1"}])


def adapter_segregation_model(params: dict):
    """谢林隔离模型：同质偏好→居住隔离。"""
    rng = random.Random(52)
    n = 400
    tolerance = float(params.get("tolerance", 0.4))
    grid = [rng.random() < 0.5 for _i in range(n)]
    steps = int(params.get("steps", 60))
    points = []
    for t in range(steps + 1):
        if t % 5 == 0:
            same_neighbor = 0
            for i in range(n):
                if grid[i] == grid[(i + 1) % n]:
                    same_neighbor += 1
            points.append({"step": t, "segregation_index": same_neighbor / n})
        for i in range(n):
            left = grid[(i - 1) % n]
            right = grid[(i + 1) % n]
            same = (left == grid[i]) + (right == grid[i])
            if same / 2.0 < tolerance:
                grid[i] = not grid[i]
    return points, _series_meta("时间步", [{"key": "segregation_index", "label": "隔离指数", "unit": "1"}])


def adapter_network_closure(params: dict):
    """网络闭合（三元闭包）：聚类系数随时间增长。"""
    rng = random.Random(53)
    n = 200
    edges = set()
    for _i in range(100):
        a, b = rng.randrange(n), rng.randrange(n)
        if a != b:
            edges.add((min(a, b), max(a, b)))
    steps = int(params.get("steps", 80))
    points = []
    for t in range(steps + 1):
        if t % 5 == 0:
            adjacency = [set() for _i in range(n)]
            for a, b in edges:
                adjacency[a].add(b)
                adjacency[b].add(a)
            triangles = 0
            for a in range(n):
                for b in adjacency[a]:
                    if b > a:
                        triangles += len(adjacency[a] & adjacency[b])
            points.append({"step": t, "triangles": triangles})
        a, b = rng.randrange(n), rng.randrange(n)
        common = set()
        adjacency = [set() for _i in range(n)]
        for x, y in edges:
            adjacency[x].add(y)
            adjacency[y].add(x)
        if a != b:
            common = adjacency[a] & adjacency[b]
        if common:
            c = list(common)[0]
            edges.add((min(a, c), max(a, c)))
            edges.add((min(b, c), max(b, c)))
        else:
            if a != b:
                edges.add((min(a, b), max(a, b)))
    return points, _series_meta("时间步", [{"key": "triangles", "label": "三角形数量", "unit": "个"}])


def adapter_status_hierarchy(params: dict):
    """地位层级：幂律地位分布。"""
    n = 100
    exponent = float(params.get("exponent", 2.0))
    points = []
    total = sum(1.0 / (i ** exponent) for i in range(1, n + 1))
    for rank in range(1, n + 1):
        share = (1.0 / (rank ** exponent)) / total
        points.append({"rank": rank, "status_share": share})
    return points, _series_meta("地位排名", [{"key": "status_share", "label": "地位占比", "unit": "1"}])


def adapter_collective_action(params: dict):
    """集体行动：参与率随群体规模变化。"""
    group_min = float(params.get("group_min", 2.0))
    group_max = float(params.get("group_max", 100.0))
    cost = float(params.get("participation_cost", 0.3))
    n = 60
    points = []
    for i in range(n):
        size = group_min + (group_max - group_min) * i / (n - 1)
        participation = 1.0 - math.exp(-size / 20.0) * (1.0 - cost)
        points.append({"group_size": size, "participation_rate": max(0.0, min(1.0, participation))})
    return points, _series_meta("群体规模", [{"key": "participation_rate", "label": "参与率", "unit": "1"}])


def adapter_rumor_spreading(params: dict):
    """谣言传播：知晓者比例演化。"""
    spread_rate = float(params.get("spread_rate", 0.3))
    initial = float(params.get("initial_aware", 0.01))
    steps = int(params.get("steps", 60))
    aware = initial
    points = []
    for t in range(steps + 1):
        points.append({"step": t, "aware_fraction": aware})
        aware += spread_rate * aware * (1.0 - aware)
    return points, _series_meta("时间步", [{"key": "aware_fraction", "label": "知晓者比例", "unit": "1"}])


def adapter_cultural_drift(params: dict):
    """文化漂移（Axelrod）：文化多样性随时间下降。"""
    rng = random.Random(54)
    n = 200
    features = 5
    traits = 10
    agents = [[rng.randrange(traits) for _f in range(features)] for _i in range(n)]
    steps = int(params.get("steps", 200))
    points = []
    for t in range(steps + 1):
        if t % 10 == 0:
            unique = len(set(tuple(a) for a in agents))
            points.append({"step": t, "cultural_diversity": unique})
        i, j = rng.randrange(n), rng.randrange(n)
        common = [f for f in range(features) if agents[i][f] == agents[j][f]]
        if common and rng.random() < len(common) / features:
            f = rng.choice(common)
            agents[i][f] = agents[j][f]
    return points, _series_meta("时间步", [{"key": "cultural_diversity", "label": "文化多样性", "unit": "种"}])


def adapter_trust_game(params: dict):
    """信任博弈：投资回报随信任度变化。"""
    trust_min = float(params.get("trust_min", 0.0))
    trust_max = float(params.get("trust_max", 1.0))
    multiplier = float(params.get("multiplier", 3.0))
    n = 60
    points = []
    for i in range(n):
        trust = trust_min + (trust_max - trust_min) * i / (n - 1)
        investor_return = multiplier * trust - trust
        trustee_gain = (multiplier - 1.0) * trust
        points.append({"trust": trust, "investor_return": investor_return, "trustee_gain": trustee_gain})
    return points, _series_meta("信任度 t", [
        {"key": "investor_return", "label": "投资者净收益", "unit": "1"},
        {"key": "trustee_gain", "label": "受托者收益", "unit": "1"},
    ])


def adapter_social_mobility(params: dict):
    """代际流动：阶层分布随时间趋向稳态。"""
    mobility = float(params.get("mobility_rate", 0.2))
    steps = int(params.get("generations", 40))
    state = [0.5, 0.3, 0.2]
    points = []
    for t in range(steps + 1):
        points.append({"generation": t, "upper": state[0], "middle": state[1], "lower": state[2]})
        new = [0.0, 0.0, 0.0]
        new[0] = state[0] * (1.0 - mobility) + state[1] * mobility * 0.5
        new[1] = state[0] * mobility * 0.7 + state[1] * (1.0 - mobility) + state[2] * mobility * 0.5
        new[2] = state[0] * mobility * 0.3 + state[1] * mobility * 0.5 + state[2] * (1.0 - mobility)
        state = new
    return points, _series_meta("代际", [
        {"key": "upper", "label": "上层占比", "unit": "1"},
        {"key": "middle", "label": "中层占比", "unit": "1"},
        {"key": "lower", "label": "下层占比", "unit": "1"},
    ])


def adapter_crime_deterrence(params: dict):
    """犯罪威慑：犯罪率随惩罚严厉度下降。"""
    severity_min = float(params.get("severity_min", 0.0))
    severity_max = float(params.get("severity_max", 10.0))
    base_crime = float(params.get("base_crime_rate", 10.0))
    elasticity = float(params.get("elasticity", 0.5))
    n = 60
    points = []
    for i in range(n):
        severity = severity_min + (severity_max - severity_min) * i / (n - 1)
        rate = base_crime * math.exp(-elasticity * severity)
        points.append({"punishment_severity": severity, "crime_rate": rate})
    return points, _series_meta("惩罚严厉度", [{"key": "crime_rate", "label": "犯罪率", "unit": "‰"}])


def adapter_digital_divide(params: dict):
    """数字鸿沟：互联网普及率随收入增长。"""
    income_min = float(params.get("income_min", 1.0))
    income_max = float(params.get("income_max", 50.0))
    saturation = float(params.get("saturation", 95.0))
    steepness = float(params.get("steepness", 0.15))
    n = 60
    points = []
    for i in range(n):
        income = income_min + (income_max - income_min) * i / (n - 1)
        adoption = saturation * (1.0 - math.exp(-steepness * income))
        points.append({"income": income, "internet_adoption": adoption})
    return points, _series_meta("人均收入（千元）", [{"key": "internet_adoption", "label": "互联网普及率 (%)", "unit": "%"}])


def adapter_household_size(params: dict):
    """家庭规模：平均家庭人口随城市化下降。"""
    urbanization_min = float(params.get("urbanization_min", 20.0))
    urbanization_max = float(params.get("urbanization_max", 90.0))
    rural_size = float(params.get("rural_household", 4.5))
    urban_size = float(params.get("urban_household", 2.6))
    n = 60
    points = []
    for i in range(n):
        urban = urbanization_min + (urbanization_max - urbanization_min) * i / (n - 1)
        avg = rural_size + (urban_size - rural_size) * urban / 100.0
        points.append({"urbanization": urban, "avg_household_size": avg})
    return points, _series_meta("城市化率 (%)", [{"key": "avg_household_size", "label": "平均家庭人口", "unit": "人"}])


def adapter_social_capital(params: dict):
    """社会资本：合作水平随网络密度增长。"""
    density_min = float(params.get("density_min", 0.0))
    density_max = float(params.get("density_max", 1.0))
    n = 60
    points = []
    for i in range(n):
        density = density_min + (density_max - density_min) * i / (n - 1)
        cooperation = 1.0 - math.exp(-3.0 * density)
        points.append({"network_density": density, "cooperation_level": cooperation})
    return points, _series_meta("网络密度", [{"key": "cooperation_level", "label": "合作水平", "unit": "1"}])


# ---------------------------------------------------------------- 第二十一轮扩充：交通科学

def adapter_greenshields_model(params: dict):
    """格林希尔兹模型：速度-密度-流量基本图。"""
    free_speed = float(params.get("free_speed_kmh", 100.0))
    jam_density = float(params.get("jam_density", 120.0))
    n = 80
    points = []
    for i in range(n):
        k = jam_density * i / (n - 1)
        v = free_speed * (1.0 - k / jam_density)
        q = k * v
        points.append({"density": k, "speed": v, "flow": q})
    return points, _series_meta("密度 k (辆/km)", [
        {"key": "speed", "label": "速度 (km/h)", "unit": "km/h"},
        {"key": "flow", "label": "流量 q (辆/h)", "unit": "辆/h"},
    ])


def adapter_car_following(params: dict):
    """跟驰模型：车辆轨迹（加速-跟驰-停车）。"""
    free_speed = float(params.get("free_speed_m_s", 20.0))
    accel = float(params.get("acceleration", 2.0))
    decel = float(params.get("deceleration", 3.0))
    seconds = float(params.get("seconds", 30.0))
    dt = 0.1
    n = int(seconds / dt)
    x_lead = 100.0
    x_follow = 0.0
    v_lead = free_speed
    v_follow = 0.0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 5 == 0:
            points.append({"t_s": t, "lead_position": x_lead, "follower_position": x_follow})
        if 10.0 <= t < 15.0:
            v_lead = max(0.0, v_lead - decel * dt)
        elif t >= 15.0 and v_lead < free_speed:
            v_lead = min(free_speed, v_lead + accel * dt)
        x_lead += v_lead * dt
        gap = x_lead - x_follow
        if gap > 12.0 and v_follow < free_speed:
            v_follow = min(free_speed, v_follow + accel * dt)
        elif gap < 8.0:
            v_follow = max(0.0, v_follow - decel * dt)
        x_follow += v_follow * dt
    return points, _series_meta("时间 (s)", [
        {"key": "lead_position", "label": "前车位置", "unit": "m"},
        {"key": "follower_position", "label": "跟驰车位置", "unit": "m"},
    ])


def adapter_traffic_fundamental(params: dict):
    """交通流基本图：自由流与拥堵支对比。"""
    q_max = float(params.get("max_flow", 2000.0))
    k_critical = float(params.get("critical_density", 30.0))
    k_jam = float(params.get("jam_density", 120.0))
    n = 80
    points = []
    for i in range(n):
        k = k_jam * i / (n - 1)
        if k <= k_critical:
            q = q_max * k / k_critical
        else:
            q = q_max * (k_jam - k) / (k_jam - k_critical)
        points.append({"density": k, "flow": q})
    return points, _series_meta("密度 k (辆/km)", [{"key": "flow", "label": "流量 q (辆/h)", "unit": "辆/h"}])


def adapter_bottleneck_queue(params: dict):
    """瓶颈排队：到达率超过通行能力→排队长度增长。"""
    arrival = float(params.get("arrival_rate", 1800.0))
    capacity = float(params.get("capacity", 1500.0))
    minutes = float(params.get("minutes", 60.0))
    dt = 0.1
    n = int(minutes / dt)
    queue = 0.0
    points = []
    for i in range(n + 1):
        t = i * dt
        if i % 10 == 0:
            points.append({"t_min": t, "queue_length": queue})
        queue = max(0.0, queue + (arrival - capacity) * dt / 60.0)
    return points, _series_meta("时间 (分钟)", [{"key": "queue_length", "label": "排队长度 (辆)", "unit": "辆"}])


def adapter_trip_generation(params: dict):
    """四阶段法-出行生成：出行量随人口/就业增长。"""
    population_min = float(params.get("population_min", 1000.0))
    population_max = float(params.get("population_max", 100000.0))
    trip_rate = float(params.get("trip_rate", 2.5))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        pop = population_min * (population_max / population_min) ** ratio
        trips = trip_rate * pop
        points.append({"population": pop, "daily_trips": trips})
    return points, _series_meta("人口", [{"key": "daily_trips", "label": "日出行量", "unit": "次/日"}])


def adapter_modal_split(params: dict):
    """方式划分（Logit）：小汽车分担率随出行时间差变化。"""
    time_diff_min = float(params.get("time_diff_min", -20.0))
    time_diff_max = float(params.get("time_diff_max", 20.0))
    sensitivity = float(params.get("sensitivity", 0.15))
    n = 60
    points = []
    for i in range(n):
        diff = time_diff_min + (time_diff_max - time_diff_min) * i / (n - 1)
        p_car = 1.0 / (1.0 + math.exp(sensitivity * diff))
        p_transit = 1.0 - p_car
        points.append({"time_difference": diff, "car_share": p_car, "transit_share": p_transit})
    return points, _series_meta("公交-小汽车时间差 (分钟)", [
        {"key": "car_share", "label": "小汽车分担率", "unit": "1"},
        {"key": "transit_share", "label": "公交分担率", "unit": "1"},
    ])


def adapter_braess_paradox(params: dict):
    """布雷斯悖论（经典 4 链路网络）：新增零成本捷径后总行程时间反而上升。"""
    demand_min = float(params.get("demand_min", 1.0))
    demand_max = float(params.get("demand_max", 10.0))
    n = 60
    points = []
    for i in range(n):
        demand = demand_min + (demand_max - demand_min) * i / (n - 1)
        # 无捷径：两条对等路径各承担一半流量，每条路径 = 10·(d/2) + ((d/2)+50)
        time_without = 10.0 * (demand / 2.0) + (demand / 2.0 + 50.0)
        # 有捷径：所有车辆走 start→A→B→end（捷径成本 0），总成本 = 10d + 0 + 10d
        time_with = 20.0 * demand
        points.append({"demand": demand, "without_new_road": time_without, "with_new_road": time_with})
    return points, _series_meta("交通需求（百辆）", [
        {"key": "without_new_road", "label": "无新路时行程时间", "unit": "分钟"},
        {"key": "with_new_road", "label": "加新路后行程时间", "unit": "分钟"},
    ])


def adapter_user_equilibrium(params: dict):
    """用户均衡 vs 系统最优：总行程时间随需求增长。"""
    demand_min = float(params.get("demand_min", 100.0))
    demand_max = float(params.get("demand_max", 2000.0))
    n = 60
    points = []
    for i in range(n):
        demand = demand_min + (demand_max - demand_min) * i / (n - 1)
        tt_ue = 40.0 + 0.05 * demand
        tt_so = 40.0 + 0.03 * demand
        points.append({"demand": demand, "user_equilibrium": tt_ue, "system_optimum": tt_so})
    return points, _series_meta("交通需求", [
        {"key": "user_equilibrium", "label": "用户均衡总时间", "unit": "分钟"},
        {"key": "system_optimum", "label": "系统最优总时间", "unit": "分钟"},
    ])


def adapter_transit_frequency(params: dict):
    """公交发车间隔：乘客平均等待时间。"""
    headway_max = float(params.get("headway_max_min", 30.0))
    n = 60
    points = []
    for i in range(n):
        headway = 1.0 + (headway_max - 1.0) * i / (n - 1)
        avg_wait = headway / 2.0
        points.append({"headway_min": headway, "avg_wait_min": avg_wait})
    return points, _series_meta("发车间隔 (分钟)", [{"key": "avg_wait_min", "label": "平均等待时间 (分钟)", "unit": "分钟"}])


def adapter_congestion_pricing(params: dict):
    """拥堵收费：最优收费随需求增长。"""
    demand_min = float(params.get("demand_min", 500.0))
    demand_max = float(params.get("demand_max", 5000.0))
    capacity = float(params.get("capacity", 3000.0))
    n = 60
    points = []
    for i in range(n):
        demand = demand_min + (demand_max - demand_min) * i / (n - 1)
        toll = max(0.0, (demand - capacity) * 0.02)
        points.append({"demand": demand, "optimal_toll": toll})
    return points, _series_meta("交通需求", [{"key": "optimal_toll", "label": "最优拥堵费", "unit": "元"}])


def adapter_parking_demand(params: dict):
    """停车需求：停车位数随出行率增长。"""
    trip_rate_min = float(params.get("trip_rate_min", 0.5))
    trip_rate_max = float(params.get("trip_rate_max", 5.0))
    area = float(params.get("area_km2", 10.0))
    n = 60
    points = []
    for i in range(n):
        rate = trip_rate_min + (trip_rate_max - trip_rate_min) * i / (n - 1)
        demand = area * rate * 200.0
        points.append({"trip_rate": rate, "parking_spaces": demand})
    return points, _series_meta("出行率", [{"key": "parking_spaces", "label": "停车需求 (个)", "unit": "个"}])


def adapter_pedestrian_flow(params: dict):
    """行人流基本图：速度随密度下降。"""
    free_speed = float(params.get("free_speed_m_s", 1.4))
    jam_density = float(params.get("jam_density", 5.4))
    n = 60
    points = []
    for i in range(n):
        k = jam_density * i / (n - 1)
        v = free_speed * (1.0 - math.exp(-1.913 * (1.0 / max(0.01, k) - 1.0 / jam_density)))
        points.append({"density": k, "speed": v})
    return points, _series_meta("行人密度 (人/m²)", [{"key": "speed", "label": "步行速度 (m/s)", "unit": "m/s"}])


def adapter_signal_timing(params: dict):
    """信号配时（Webster）：最优周期时长随流量变化。"""
    flow_min = float(params.get("flow_min", 200.0))
    flow_max = float(params.get("flow_max", 2000.0))
    n = 60
    points = []
    for i in range(n):
        flow = flow_min + (flow_max - flow_min) * i / (n - 1)
        cycle = 1.5 * 5.0 + 5.0 / (1.0 - min(0.95, flow / 3600.0))
        cycle = max(30.0, min(cycle, 120.0))
        points.append({"flow": flow, "optimal_cycle_s": cycle})
    return points, _series_meta("车流量 (辆/h)", [{"key": "optimal_cycle_s", "label": "最优周期时长 (s)", "unit": "s"}])


def adapter_accident_risk(params: dict):
    """事故风险：风险随速度幂律增长。"""
    v_min = float(params.get("speed_min_kmh", 30.0))
    v_max = float(params.get("speed_max_kmh", 160.0))
    exponent = float(params.get("power_exponent", 4.0))
    n = 60
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        risk = (v / 50.0) ** exponent
        points.append({"speed_kmh": v, "relative_risk": risk})
    return points, _series_meta("车速 (km/h)", [{"key": "relative_risk", "label": "相对事故风险", "unit": "1"}])


def adapter_last_mile_logistics(params: dict):
    """末端配送：单件成本随人口密度下降。"""
    density_min = float(params.get("density_min_km2", 100.0))
    density_max = float(params.get("density_max_km2", 10000.0))
    fixed_route_cost = float(params.get("fixed_route_cost", 200.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        density = density_min * (density_max / density_min) ** ratio
        packages = density * 0.2
        cost = fixed_route_cost / packages + 1.0
        points.append({"population_density": density, "cost_per_package": cost})
    return points, _series_meta("人口密度 (人/km²)", [{"key": "cost_per_package", "label": "单件配送成本 (元)", "unit": "元"}])


# ---------------------------------------------------------------- 第二十二轮扩充：金融数学

def _norm_cdf(x: float) -> float:
    return 0.5 * (1.0 + math.erf(x / math.sqrt(2.0)))


def adapter_black_scholes(params: dict):
    """布莱克-舒尔斯：看涨期权价格随股价变化。"""
    strike = float(params.get("strike_price", 100.0))
    rate = float(params.get("risk_free_rate", 0.03))
    sigma = float(params.get("volatility", 0.25))
    maturity = float(params.get("maturity_years", 1.0))
    s_min = float(params.get("spot_min", 50.0))
    s_max = float(params.get("spot_max", 200.0))
    n = 80
    points = []
    for i in range(n):
        s = s_min + (s_max - s_min) * i / (n - 1)
        d1 = (math.log(s / strike) + (rate + sigma * sigma / 2.0) * maturity) / (sigma * math.sqrt(maturity))
        d2 = d1 - sigma * math.sqrt(maturity)
        price = s * _norm_cdf(d1) - strike * math.exp(-rate * maturity) * _norm_cdf(d2)
        points.append({"spot_price": s, "call_price": price})
    return points, _series_meta("股票价格 S", [{"key": "call_price", "label": "看涨期权价格", "unit": "元"}])


def adapter_option_payoff(params: dict):
    """期权到期损益：看涨/看跌收益曲线。"""
    strike = float(params.get("strike_price", 100.0))
    premium = float(params.get("premium", 5.0))
    s_min = float(params.get("spot_min", 60.0))
    s_max = float(params.get("spot_max", 140.0))
    n = 80
    points = []
    for i in range(n):
        s = s_min + (s_max - s_min) * i / (n - 1)
        call = max(0.0, s - strike) - premium
        put = max(0.0, strike - s) - premium
        points.append({"spot_price": s, "call_payoff": call, "put_payoff": put})
    return points, _series_meta("到期股价", [
        {"key": "call_payoff", "label": "看涨期权损益", "unit": "元"},
        {"key": "put_payoff", "label": "看跌期权损益", "unit": "元"},
    ])


def adapter_binomial_tree(params: dict):
    """二叉树定价：期权价格随步数收敛。"""
    strike = float(params.get("strike_price", 100.0))
    spot = float(params.get("spot_price", 100.0))
    rate = float(params.get("risk_free_rate", 0.03))
    sigma = float(params.get("volatility", 0.25))
    maturity = float(params.get("maturity_years", 1.0))
    steps_max = int(params.get("steps_max", 100))
    points = []
    for steps in range(2, steps_max + 1, 2):
        dt = maturity / steps
        u = math.exp(sigma * math.sqrt(dt))
        d = 1.0 / u
        p = (math.exp(rate * dt) - d) / (u - d)
        values = [max(0.0, spot * (u ** j) * (d ** (steps - j)) - strike) for j in range(steps + 1)]
        for _i in range(steps):
            values = [math.exp(-rate * dt) * (p * values[j + 1] + (1.0 - p) * values[j]) for j in range(len(values) - 1)]
        points.append({"steps": steps, "option_price": values[0]})
    return points, _series_meta("二叉树步数", [{"key": "option_price", "label": "期权价格", "unit": "元"}])


def adapter_portfolio_frontier(params: dict):
    """投资组合前沿：两资产风险-收益权衡。"""
    r1 = float(params.get("return1", 0.10))
    r2 = float(params.get("return2", 0.18))
    s1 = float(params.get("std1", 0.15))
    s2 = float(params.get("std2", 0.30))
    rho = float(params.get("correlation", 0.2))
    n = 80
    points = []
    for i in range(n):
        w = float(i) / (n - 1)
        ret = w * r1 + (1.0 - w) * r2
        risk = math.sqrt((w * s1) ** 2 + ((1.0 - w) * s2) ** 2 + 2.0 * w * (1.0 - w) * rho * s1 * s2)
        points.append({"weight": w, "expected_return": ret, "risk": risk})
    return points, _series_meta("资产1权重 w", [
        {"key": "expected_return", "label": "期望收益", "unit": "1"},
        {"key": "risk", "label": "风险（标准差）", "unit": "1"},
    ])


def adapter_capm(params: dict):
    """资本资产定价模型：期望收益随 β 变化（证券市场线）。"""
    risk_free = float(params.get("risk_free_rate", 0.03))
    market_return = float(params.get("market_return", 0.10))
    beta_min = float(params.get("beta_min", 0.0))
    beta_max = float(params.get("beta_max", 2.5))
    n = 60
    points = []
    for i in range(n):
        beta = beta_min + (beta_max - beta_min) * i / (n - 1)
        expected = risk_free + beta * (market_return - risk_free)
        points.append({"beta": beta, "expected_return": expected})
    return points, _series_meta("贝塔系数 β", [{"key": "expected_return", "label": "期望收益率", "unit": "1"}])


def adapter_bond_pricing(params: dict):
    """债券定价：价格随到期收益率变化。"""
    face_value = float(params.get("face_value", 1000.0))
    coupon_rate = float(params.get("coupon_rate", 0.05))
    years = float(params.get("years", 10.0))
    y_min = float(params.get("yield_min", 0.01))
    y_max = float(params.get("yield_max", 0.15))
    n = 80
    points = []
    for i in range(n):
        y = y_min + (y_max - y_min) * i / (n - 1)
        coupon = face_value * coupon_rate
        price = sum(coupon / ((1.0 + y) ** t) for t in range(1, int(years) + 1)) + face_value / ((1.0 + y) ** years)
        points.append({"yield": y, "bond_price": price})
    return points, _series_meta("到期收益率", [{"key": "bond_price", "label": "债券价格", "unit": "元"}])


def adapter_duration_convexity(params: dict):
    """久期与凸性：价格变动近似 vs 精确。"""
    face_value = float(params.get("face_value", 1000.0))
    coupon_rate = float(params.get("coupon_rate", 0.05))
    years = float(params.get("years", 10.0))
    y0 = float(params.get("current_yield", 0.05))
    dy_max = float(params.get("yield_change_max", 0.03))
    coupon = face_value * coupon_rate
    price0 = sum(coupon / ((1.0 + y0) ** t) for t in range(1, int(years) + 1)) + face_value / ((1.0 + y0) ** years)
    macaulay = sum(t * coupon / ((1.0 + y0) ** t) for t in range(1, int(years) + 1)) / price0 + years * face_value / ((1.0 + y0) ** years) / price0
    duration = macaulay / (1.0 + y0)
    convexity = sum(t * (t + 1) * coupon / ((1.0 + y0) ** (t + 2)) for t in range(1, int(years) + 1)) / price0 / ((1.0 + y0) ** 2)
    n = 60
    points = []
    for i in range(n):
        dy = -dy_max + 2.0 * dy_max * i / (n - 1)
        price_exact = sum(coupon / ((1.0 + y0 + dy) ** t) for t in range(1, int(years) + 1)) + face_value / ((1.0 + y0 + dy) ** years)
        price_approx = price0 * (1.0 - duration * dy + 0.5 * convexity * dy * dy)
        points.append({"yield_change": dy, "exact_price": price_exact, "duration_approx": price_approx})
    return points, _series_meta("收益率变动 Δy", [
        {"key": "exact_price", "label": "精确价格", "unit": "元"},
        {"key": "duration_approx", "label": "久期+凸性近似", "unit": "元"},
    ])


def adapter_annuity_pv(params: dict):
    """年金现值：PV 随折现率变化。"""
    payment = float(params.get("payment", 10000.0))
    years = float(params.get("years", 20.0))
    r_min = float(params.get("rate_min", 0.01))
    r_max = float(params.get("rate_max", 0.2))
    n = 60
    points = []
    for i in range(n):
        r = r_min + (r_max - r_min) * i / (n - 1)
        pv = payment * (1.0 - (1.0 + r) ** (-years)) / r
        points.append({"rate": r, "present_value": pv})
    return points, _series_meta("折现率 r", [{"key": "present_value", "label": "年金现值", "unit": "元"}])


def adapter_value_at_risk(params: dict):
    """风险价值：VaR 随置信水平提高。"""
    portfolio_value = float(params.get("portfolio_value", 1000000.0))
    sigma = float(params.get("volatility", 0.02))
    conf_min = float(params.get("confidence_min", 0.90))
    conf_max = float(params.get("confidence_max", 0.999))
    n = 60
    points = []
    for i in range(n):
        conf = conf_min + (conf_max - conf_min) * i / (n - 1)
        z = math.sqrt(2.0) * _erfinv(2.0 * conf - 1.0)
        var = portfolio_value * sigma * z
        points.append({"confidence": conf, "var": var})
    return points, _series_meta("置信水平", [{"key": "var", "label": "风险价值 VaR (元)", "unit": "元"}])


def adapter_sharpe_ratio(params: dict):
    """夏普比率：随资产配置权重变化。"""
    r1 = float(params.get("return1", 0.12))
    r2 = float(params.get("return2", 0.20))
    s1 = float(params.get("std1", 0.18))
    s2 = float(params.get("std2", 0.35))
    risk_free = float(params.get("risk_free_rate", 0.03))
    rho = float(params.get("correlation", 0.3))
    n = 80
    points = []
    for i in range(n):
        w = float(i) / (n - 1)
        ret = w * r1 + (1.0 - w) * r2
        risk = math.sqrt((w * s1) ** 2 + ((1.0 - w) * s2) ** 2 + 2.0 * w * (1.0 - w) * rho * s1 * s2)
        sharpe = (ret - risk_free) / risk if risk > 0 else 0.0
        points.append({"weight": w, "sharpe_ratio": sharpe})
    return points, _series_meta("资产1权重 w", [{"key": "sharpe_ratio", "label": "夏普比率", "unit": "1"}])


def adapter_geometric_brownian(params: dict):
    """几何布朗运动：模拟股价路径（3 条）。"""
    rng = random.Random(60)
    spot = float(params.get("spot_price", 100.0))
    mu = float(params.get("drift", 0.08))
    sigma = float(params.get("volatility", 0.25))
    years = float(params.get("years", 2.0))
    dt = 0.01
    n = int(years / dt)
    paths = [[spot] for _p in range(3)]
    for _i in range(n):
        for p in range(3):
            paths[p].append(paths[p][-1] * math.exp((mu - sigma * sigma / 2.0) * dt + sigma * math.sqrt(dt) * rng.gauss(0, 1)))
    points = []
    for i in range(n + 1):
        points.append({"t_year": round(i * dt, 2), "path1": paths[0][i], "path2": paths[1][i], "path3": paths[2][i]})
    return points, _series_meta("时间 (年)", [
        {"key": "path1", "label": "模拟路径 1", "unit": "元"},
        {"key": "path2", "label": "模拟路径 2", "unit": "元"},
        {"key": "path3", "label": "模拟路径 3", "unit": "元"},
    ])


def adapter_monte_carlo_option(params: dict):
    """蒙特卡洛期权定价：价格随模拟次数收敛。"""
    rng = random.Random(61)
    spot = float(params.get("spot_price", 100.0))
    strike = float(params.get("strike_price", 100.0))
    rate = float(params.get("risk_free_rate", 0.03))
    sigma = float(params.get("volatility", 0.25))
    maturity = float(params.get("maturity_years", 1.0))
    n_max = int(params.get("n_max", 50000))
    points = []
    step = max(1000, n_max // 40)
    running = 0.0
    for i in range(1, n_max + 1):
        z = rng.gauss(0, 1)
        st = spot * math.exp((rate - sigma * sigma / 2.0) * maturity + sigma * math.sqrt(maturity) * z)
        running += max(0.0, st - strike)
        if i % step == 0:
            points.append({"simulations": i, "option_price": math.exp(-rate * maturity) * running / i})
    return points, _series_meta("模拟次数", [{"key": "option_price", "label": "蒙特卡洛期权价", "unit": "元"}])


def adapter_interest_rate_swap(params: dict):
    """利率互换：互换价值随浮动利率变化。"""
    notional = float(params.get("notional", 10000000.0))
    fixed_rate = float(params.get("fixed_rate", 0.04))
    years = float(params.get("years", 5.0))
    float_min = float(params.get("float_min", 0.01))
    float_max = float(params.get("float_max", 0.10))
    n = 60
    points = []
    for i in range(n):
        f = float_min + (float_max - float_min) * i / (n - 1)
        value = notional * (f - fixed_rate) * years
        points.append({"floating_rate": f, "swap_value": value})
    return points, _series_meta("浮动利率", [{"key": "swap_value", "label": "互换价值", "unit": "元"}])


def adapter_loan_amortization(params: dict):
    """贷款摊销：剩余本金随月数下降。"""
    principal = float(params.get("principal", 1000000.0))
    annual_rate = float(params.get("annual_rate", 0.045))
    months = int(params.get("months", 360))
    monthly = annual_rate / 12.0
    payment = principal * monthly * (1.0 + monthly) ** months / ((1.0 + monthly) ** months - 1.0)
    balance = principal
    points = []
    for m in range(months + 1):
        if m % 12 == 0:
            points.append({"month": m, "balance": balance})
        if m < months:
            balance = balance * (1.0 + monthly) - payment
    return points, _series_meta("月数", [{"key": "balance", "label": "剩余本金 (元)", "unit": "元"}])


def adapter_dividend_discount(params: dict):
    """股利贴现：股价随增长率变化。"""
    dividend = float(params.get("dividend", 2.0))
    required = float(params.get("required_return", 0.10))
    g_min = float(params.get("growth_min", 0.0))
    g_max = float(params.get("growth_max", 0.095))
    n = 60
    points = []
    for i in range(n):
        g = g_min + (g_max - g_min) * i / (n - 1)
        g = min(g, required - 1e-9)
        price = dividend * (1.0 + g) / (required - g) if required > g else float("inf")
        points.append({"growth_rate": g, "stock_price": price})
    return points, _series_meta("股利增长率 g", [{"key": "stock_price", "label": "理论股价", "unit": "元"}])


def adapter_credit_spread(params: dict):
    """信用利差：违约概率→利差。"""
    recovery = float(params.get("recovery_rate", 0.4))
    p_min = float(params.get("default_prob_min", 0.001))
    p_max = float(params.get("default_prob_max", 0.3))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        p = p_min * (p_max / p_min) ** ratio
        spread = (1.0 - recovery) * p / (1.0 - (1.0 - recovery) * p)
        points.append({"default_probability": p, "credit_spread": spread})
    return points, _series_meta("违约概率", [{"key": "credit_spread", "label": "信用利差", "unit": "1"}])


# ---------------------------------------------------------------- 第二十三轮扩充：地球科学

def adapter_gutenberg_richter(params: dict):
    """古登堡-里希特定律：logN=a-bM，扫描震级。"""
    a_value = float(params.get("a_value", 6.0))
    b_value = float(params.get("b_value", 1.0))
    m_min = float(params.get("magnitude_min", 2.0))
    m_max = float(params.get("magnitude_max", 8.0))
    n = 60
    points = []
    for i in range(n):
        m = m_min + (m_max - m_min) * i / (n - 1)
        log_n = a_value - b_value * m
        points.append({"magnitude": m, "log_frequency": log_n, "frequency": 10.0 ** log_n})
    return points, _series_meta("震级 M", [
        {"key": "log_frequency", "label": "对数频度 logN", "unit": "1"},
        {"key": "frequency", "label": "年发生次数 N", "unit": "次/年"},
    ])


def adapter_richter_energy(params: dict):
    """地震能量：logE=1.5M+4.8，扫描震级。"""
    m_min = float(params.get("magnitude_min", 2.0))
    m_max = float(params.get("magnitude_max", 9.0))
    n = 60
    points = []
    for i in range(n):
        m = m_min + (m_max - m_min) * i / (n - 1)
        energy = 10.0 ** (1.5 * m + 4.8)
        points.append({"magnitude": m, "energy_j": energy})
    return points, _series_meta("震级 M", [{"key": "energy_j", "label": "释放能量 (J)", "unit": "J"}])


def adapter_seismic_wave_speed(params: dict):
    """地震波速：Vp=√((K+4μ/3)/ρ)，扫描密度。"""
    bulk_modulus = float(params.get("bulk_modulus_GPa", 80.0))
    shear_modulus = float(params.get("shear_modulus_GPa", 40.0))
    rho_min = float(params.get("density_min", 2000.0))
    rho_max = float(params.get("density_max", 4000.0))
    n = 60
    points = []
    for i in range(n):
        rho = rho_min + (rho_max - rho_min) * i / (n - 1)
        vp = math.sqrt((bulk_modulus + 4.0 * shear_modulus / 3.0) * 1e9 / rho)
        vs = math.sqrt(shear_modulus * 1e9 / rho)
        points.append({"density": rho, "p_wave": vp, "s_wave": vs})
    return points, _series_meta("岩石密度 (kg/m³)", [
        {"key": "p_wave", "label": "P 波速度 (m/s)", "unit": "m/s"},
        {"key": "s_wave", "label": "S 波速度 (m/s)", "unit": "m/s"},
    ])


def adapter_ocean_floor_subsidence(params: dict):
    """海底沉降（半空间冷却）：d=2500+350√t，扫描洋壳年龄。"""
    t_max = float(params.get("age_max_myr", 100.0))
    n = 60
    points = []
    for i in range(n):
        t = t_max * i / (n - 1)
        depth = 2500.0 + 350.0 * math.sqrt(t)
        points.append({"age_myr": t, "depth_m": depth})
    return points, _series_meta("洋壳年龄 (百万年)", [{"key": "depth_m", "label": "海底深度 (m)", "unit": "m"}])


def adapter_geothermal_gradient(params: dict):
    """地温梯度：温度随深度线性升高。"""
    surface_temp = float(params.get("surface_temp_C", 15.0))
    gradient = float(params.get("gradient_C_km", 25.0))
    depth_max = float(params.get("depth_max_km", 5.0))
    n = 60
    points = []
    for i in range(n):
        depth = depth_max * i / (n - 1)
        temp = surface_temp + gradient * depth
        points.append({"depth_km": depth, "temperature_C": temp})
    return points, _series_meta("深度 (km)", [{"key": "temperature_C", "label": "地下温度 (°C)", "unit": "°C"}])


def adapter_groundwater_drawdown(params: dict):
    """地下水位降深：距抽水井距离增大而降深减小。"""
    pumping_rate = float(params.get("pumping_rate", 1000.0))
    transmissivity = float(params.get("transmissivity", 500.0))
    r_min = float(params.get("distance_min_m", 10.0))
    r_max = float(params.get("distance_max_m", 1000.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        r = r_min * (r_max / r_min) ** ratio
        drawdown = pumping_rate / (2.0 * math.pi * transmissivity) * math.log(r_max / r)
        points.append({"distance_m": r, "drawdown_m": drawdown})
    return points, _series_meta("距抽水井距离 (m)", [{"key": "drawdown_m", "label": "水位降深 (m)", "unit": "m"}])


def adapter_soil_erosion(params: dict):
    """土壤侵蚀（USLE 简化）：A=R·K·LS·C·P，扫描坡度因子。"""
    rainfall = float(params.get("rainfall_factor", 100.0))
    erodibility = float(params.get("erodibility", 0.3))
    slope_min = float(params.get("slope_factor_min", 0.5))
    slope_max = float(params.get("slope_factor_max", 20.0))
    cover = float(params.get("cover_factor", 0.5))
    n = 60
    points = []
    for i in range(n):
        ls = slope_min + (slope_max - slope_min) * i / (n - 1)
        erosion = rainfall * erodibility * ls * cover
        points.append({"slope_factor": ls, "erosion_rate": erosion})
    return points, _series_meta("坡度因子 LS", [{"key": "erosion_rate", "label": "侵蚀速率 (吨/公顷·年)", "unit": "吨/公顷·年"}])


def adapter_chemical_weathering(params: dict):
    """化学风化：速率随温度升高（阿伦尼乌斯式）。"""
    t_min = float(params.get("temp_min_C", 0.0))
    t_max = float(params.get("temp_max_C", 40.0))
    base_rate = float(params.get("base_rate", 1.0))
    sensitivity = float(params.get("sensitivity", 0.08))
    n = 60
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        rate = base_rate * math.exp(sensitivity * t)
        points.append({"temp_C": t, "weathering_rate": rate})
    return points, _series_meta("温度 (°C)", [{"key": "weathering_rate", "label": "风化速率（相对）", "unit": "1"}])


def adapter_atmospheric_lapse(params: dict):
    """对流层气温直减率：温度随海拔下降。"""
    sea_level_temp = float(params.get("sea_level_temp_C", 25.0))
    lapse = float(params.get("lapse_rate", 6.5))
    altitude_max = float(params.get("altitude_max_km", 12.0))
    n = 60
    points = []
    for i in range(n):
        h = altitude_max * i / (n - 1)
        temp = sea_level_temp - lapse * h
        points.append({"altitude_km": h, "temperature_C": temp})
    return points, _series_meta("海拔 (km)", [{"key": "temperature_C", "label": "气温 (°C)", "unit": "°C"}])


def adapter_peak_discharge(params: dict):
    """洪峰流量（推理公式）：Q=C·i·A，扫描流域面积。"""
    runoff_coefficient = float(params.get("runoff_coefficient", 0.6))
    rainfall_intensity = float(params.get("rainfall_intensity", 50.0))
    area_min = float(params.get("area_min_km2", 1.0))
    area_max = float(params.get("area_max_km2", 500.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        area = area_min * (area_max / area_min) ** ratio
        q = runoff_coefficient * rainfall_intensity * area / 3.6
        points.append({"basin_area_km2": area, "peak_discharge_m3_s": q})
    return points, _series_meta("流域面积 (km²)", [{"key": "peak_discharge_m3_s", "label": "洪峰流量 (m³/s)", "unit": "m³/s"}])


def adapter_glacier_mass_balance(params: dict):
    """冰川物质平衡：随海拔由负转正。"""
    equilibrium_line = float(params.get("equilibrium_altitude_m", 3000.0))
    gradient = float(params.get("balance_gradient", 0.005))
    alt_min = float(params.get("altitude_min_m", 2000.0))
    alt_max = float(params.get("altitude_max_m", 4000.0))
    n = 60
    points = []
    for i in range(n):
        alt = alt_min + (alt_max - alt_min) * i / (n - 1)
        balance = gradient * (alt - equilibrium_line)
        points.append({"altitude_m": alt, "mass_balance": balance})
    return points, _series_meta("海拔 (m)", [{"key": "mass_balance", "label": "物质平衡 (m/年)", "unit": "m/年"}])


def adapter_isostatic_rebound(params: dict):
    """冰后回弹：地表回升随时间指数衰减。"""
    total_rebound = float(params.get("total_rebound_m", 300.0))
    relaxation = float(params.get("relaxation_time_yr", 3000.0))
    years = float(params.get("years", 15000.0))
    n = 80
    points = []
    for i in range(n):
        t = years * i / (n - 1)
        rebound = total_rebound * (1.0 - math.exp(-t / relaxation))
        points.append({"t_years": t, "rebound_m": rebound})
    return points, _series_meta("时间 (年)", [{"key": "rebound_m", "label": "地表回升 (m)", "unit": "m"}])


def adapter_sediment_transport(params: dict):
    """推移质输沙：输沙率随流速幂律增长。"""
    v_min = float(params.get("velocity_min_m_s", 0.3))
    v_max = float(params.get("velocity_max_m_s", 2.0))
    coefficient = float(params.get("coefficient", 0.01))
    exponent = float(params.get("exponent", 4.0))
    n = 60
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        qs = coefficient * (v ** exponent)
        points.append({"velocity_m_s": v, "sediment_rate": qs})
    return points, _series_meta("流速 (m/s)", [{"key": "sediment_rate", "label": "输沙率 (kg/m·s)", "unit": "kg/m·s"}])


def adapter_aquifer_recharge(params: dict):
    """含水层补给：补给量随降雨线性增长。"""
    rainfall_min = float(params.get("rainfall_min_mm", 100.0))
    rainfall_max = float(params.get("rainfall_max_mm", 2000.0))
    infiltration = float(params.get("infiltration_coefficient", 0.25))
    n = 60
    points = []
    for i in range(n):
        rain = rainfall_min + (rainfall_max - rainfall_min) * i / (n - 1)
        recharge = rain * infiltration
        points.append({"rainfall_mm": rain, "recharge_mm": recharge})
    return points, _series_meta("年降雨量 (mm)", [{"key": "recharge_mm", "label": "年补给量 (mm)", "unit": "mm"}])


def adapter_magma_cooling(params: dict):
    """岩浆冷却：侵入体冷却时间与厚度平方成正比。"""
    thickness_min = float(params.get("thickness_min_m", 10.0))
    thickness_max = float(params.get("thickness_max_m", 1000.0))
    diffusivity = float(params.get("diffusivity", 1e-6))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        l = thickness_min * (thickness_max / thickness_min) ** ratio
        t_cool = l * l / (4.0 * diffusivity) / (365.0 * 86400.0)
        points.append({"thickness_m": l, "cooling_time_years": t_cool})
    return points, _series_meta("侵入体厚度 (m)", [{"key": "cooling_time_years", "label": "冷却时间 (年)", "unit": "年"}])


def adapter_isotope_fractionation(params: dict):
    """氧同位素分馏：δ¹⁸O 随温度降低。"""
    t_min = float(params.get("temp_min_C", 0.0))
    t_max = float(params.get("temp_max_C", 30.0))
    n = 60
    points = []
    for i in range(n):
        t = t_min + (t_max - t_min) * i / (n - 1)
        delta = 0.0 - 0.23 * t
        points.append({"temp_C": t, "delta_18O": delta})
    return points, _series_meta("温度 (°C)", [{"key": "delta_18O", "label": "δ¹⁸O (‰)", "unit": "‰"}])


# ---------------------------------------------------------------- 第二十四轮扩充：天文学

def adapter_orbital_velocity(params: dict):
    """轨道速度：v=√(GM/r)，扫描轨道半径。"""
    mass = float(params.get("central_mass", 1.989e30))
    r_min = float(params.get("radius_min_au", 0.1))
    r_max = float(params.get("radius_max_au", 50.0))
    g = 6.67430e-11
    n = 60
    points = []
    for i in range(n):
        r_au = r_min + (r_max - r_min) * i / (n - 1)
        r = r_au * 1.496e11
        v = math.sqrt(g * mass / r)
        points.append({"radius_au": r_au, "velocity_km_s": v / 1000.0})
    return points, _series_meta("轨道半径 (AU)", [{"key": "velocity_km_s", "label": "轨道速度 (km/s)", "unit": "km/s"}])


def adapter_hill_sphere(params: dict):
    """希尔球：rH=a·(m/3M)^(1/3)，扫描质量比。"""
    a_au = float(params.get("semi_major_au", 1.0))
    ratio_min = float(params.get("mass_ratio_min", 1e-6))
    ratio_max = float(params.get("mass_ratio_max", 0.01))
    n = 60
    points = []
    for i in range(n):
        ratio = ratio_min + (ratio_max - ratio_min) * i / (n - 1)
        rh = a_au * (ratio / 3.0) ** (1.0 / 3.0)
        points.append({"mass_ratio": ratio, "hill_radius_au": rh})
    return points, _series_meta("质量比 m/M", [{"key": "hill_radius_au", "label": "希尔球半径 (AU)", "unit": "AU"}])


def adapter_stellar_magnitude(params: dict):
    """视星等：m=M+5lg(d/10)，扫描距离。"""
    absolute_mag = float(params.get("absolute_magnitude", 4.8))
    d_min = float(params.get("distance_min_pc", 1.0))
    d_max = float(params.get("distance_max_pc", 10000.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        d = d_min * (d_max / d_min) ** ratio
        m = absolute_mag + 5.0 * math.log10(d / 10.0)
        points.append({"distance_pc": d, "apparent_magnitude": m})
    return points, _series_meta("距离 (秒差距)", [{"key": "apparent_magnitude", "label": "视星等 m", "unit": "等"}])


def adapter_parallax_distance(params: dict):
    """视差测距：d=1/p，扫描视差角。"""
    p_min = float(params.get("parallax_min", 0.001))
    p_max = float(params.get("parallax_max", 1.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        p = p_min * (p_max / p_min) ** ratio
        d = 1.0 / p
        points.append({"parallax_arcsec": p, "distance_pc": d})
    return points, _series_meta("视差 (角秒)", [{"key": "distance_pc", "label": "距离 (pc)", "unit": "pc"}])


def adapter_hr_main_sequence(params: dict):
    """主序星质光关系：L≈M^3.5，扫描恒星质量。"""
    m_min = float(params.get("mass_min", 0.5))
    m_max = float(params.get("mass_max", 30.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        m = m_min * (m_max / m_min) ** ratio
        luminosity = m ** 3.5
        points.append({"mass_solar": m, "luminosity": luminosity})
    return points, _series_meta("恒星质量 (M☉)", [{"key": "luminosity", "label": "光度 (L☉)", "unit": "L☉"}])


def adapter_stellar_lifetime(params: dict):
    """恒星寿命：t∝M^-2.5，扫描质量。"""
    m_min = float(params.get("mass_min", 0.5))
    m_max = float(params.get("mass_max", 30.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        m = m_min * (m_max / m_min) ** ratio
        lifetime = 10.0 * (m ** -2.5)
        points.append({"mass_solar": m, "lifetime_gyr": lifetime})
    return points, _series_meta("恒星质量 (M☉)", [{"key": "lifetime_gyr", "label": "主序寿命 (十亿年)", "unit": "十亿年"}])


def adapter_schwarzschild_radius(params: dict):
    """史瓦西半径：rs=2GM/c²，扫描质量。"""
    m_min = float(params.get("mass_min_solar", 1.0))
    m_max = float(params.get("mass_max_solar", 1e9))
    g = 6.67430e-11
    c = 299792458.0
    msun = 1.989e30
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        m = m_min * (m_max / m_min) ** ratio
        rs = 2.0 * g * m * msun / (c * c)
        points.append({"mass_solar": m, "schwarzschild_km": rs / 1000.0})
    return points, _series_meta("质量 (M☉)", [{"key": "schwarzschild_km", "label": "史瓦西半径 (km)", "unit": "km"}])


def adapter_hubble_law(params: dict):
    """哈勃定律：v=H0·d，扫描距离。"""
    h0 = float(params.get("hubble_constant", 70.0))
    d_max = float(params.get("distance_max_mpc", 500.0))
    n = 60
    points = []
    for i in range(n):
        d = d_max * i / (n - 1)
        v = h0 * d
        points.append({"distance_mpc": d, "velocity_km_s": v})
    return points, _series_meta("距离 (Mpc)", [{"key": "velocity_km_s", "label": "退行速度 (km/s)", "unit": "km/s"}])


def adapter_cosmological_redshift(params: dict):
    """宇宙学红移：z≈v/c，扫描退行速度。"""
    v_min = float(params.get("velocity_min_km_s", 1000.0))
    v_max = float(params.get("velocity_max_km_s", 200000.0))
    c = 299792.458
    n = 60
    points = []
    for i in range(n):
        v = v_min + (v_max - v_min) * i / (n - 1)
        z = v / c
        points.append({"velocity_km_s": v, "redshift_z": z})
    return points, _series_meta("退行速度 (km/s)", [{"key": "redshift_z", "label": "红移 z", "unit": "1"}])


def adapter_scale_factor(params: dict):
    """宇宙尺度因子：物质主导 a∝t^(2/3)。"""
    years = float(params.get("years_gyr", 13.8))
    n = 80
    points = []
    for i in range(n):
        t = 0.1 + (years - 0.1) * i / (n - 1)
        a = (t / years) ** (2.0 / 3.0)
        points.append({"time_gyr": t, "scale_factor": a})
    return points, _series_meta("宇宙年龄 (十亿年)", [{"key": "scale_factor", "label": "尺度因子 a", "unit": "1"}])


def adapter_roche_limit(params: dict):
    """洛希极限：d=1.26R(ρM/ρm)^(1/3)，扫描密度比。"""
    planet_radius = float(params.get("planet_radius_km", 6371.0))
    ratio_min = float(params.get("density_ratio_min", 0.5))
    ratio_max = float(params.get("density_ratio_max", 5.0))
    n = 60
    points = []
    for i in range(n):
        ratio = ratio_min + (ratio_max - ratio_min) * i / (n - 1)
        d = 1.26 * planet_radius * (ratio ** (1.0 / 3.0))
        points.append({"density_ratio": ratio, "roche_limit_km": d})
    return points, _series_meta("密度比 ρM/ρm", [{"key": "roche_limit_km", "label": "洛希极限 (km)", "unit": "km"}])


def adapter_tidal_force(params: dict):
    """潮汐力：F∝1/r³，扫描距离。"""
    r_min = float(params.get("distance_min_km", 10000.0))
    r_max = float(params.get("distance_max_km", 100000.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        r = r_min * (r_max / r_min) ** ratio
        force = 1.0 / (r ** 3)
        points.append({"distance_km": r, "tidal_force": force / (1.0 / (r_min ** 3))})
    return points, _series_meta("距离 (km)", [{"key": "tidal_force", "label": "相对潮汐力", "unit": "1"}])


def adapter_synodic_period(params: dict):
    """会合周期：1/S=|1/P1-1/P2|，扫描外行星周期。"""
    p_inner = float(params.get("inner_period_days", 365.25))
    p2_min = float(params.get("outer_min_days", 400.0))
    p2_max = float(params.get("outer_max_days", 2000.0))
    n = 60
    points = []
    for i in range(n):
        p2 = p2_min + (p2_max - p2_min) * i / (n - 1)
        if abs(p2 - p_inner) < 1e-6:
            continue
        s = 1.0 / abs(1.0 / p_inner - 1.0 / p2)
        points.append({"outer_period_days": p2, "synodic_period_days": s})
    return points, _series_meta("外行星周期 (天)", [{"key": "synodic_period_days", "label": "会合周期 (天)", "unit": "天"}])


def adapter_habitable_zone(params: dict):
    """宜居带：内外边界随恒星光度变化。"""
    lum_min = float(params.get("luminosity_min", 0.1))
    lum_max = float(params.get("luminosity_max", 5.0))
    n = 60
    points = []
    for i in range(n):
        lum = lum_min + (lum_max - lum_min) * i / (n - 1)
        inner = math.sqrt(lum / 1.1)
        outer = math.sqrt(lum / 0.53)
        points.append({"luminosity": lum, "inner_edge_au": inner, "outer_edge_au": outer})
    return points, _series_meta("恒星光度 (L☉)", [
        {"key": "inner_edge_au", "label": "宜居带内缘 (AU)", "unit": "AU"},
        {"key": "outer_edge_au", "label": "宜居带外缘 (AU)", "unit": "AU"},
    ])


def adapter_radial_velocity_method(params: dict):
    """视向速度法：K=28.4·m·(P/年)^(-1/3)·M^(-2/3) m/s（圆轨道），扫描行星质量。"""
    mass_min = float(params.get("planet_mass_min", 0.1))
    mass_max = float(params.get("planet_mass_max", 10.0))
    star_mass = float(params.get("star_mass", 1.0))
    period_days = float(params.get("orbital_period_days", 365.25))
    n = 60
    points = []
    for i in range(n):
        m = mass_min + (mass_max - mass_min) * i / (n - 1)
        k = 28.4 * m * ((period_days / 365.25) ** (-1.0 / 3.0)) * (star_mass ** (-2.0 / 3.0))
        points.append({"planet_mass": m, "rv_amplitude_m_s": k})
    return points, _series_meta("行星质量 (木星质量)", [{"key": "rv_amplitude_m_s", "label": "视向速度振幅 (m/s)", "unit": "m/s"}])


def adapter_supernova_light_curve(params: dict):
    """超新星光变曲线：峰值后指数衰减。"""
    peak_lum = float(params.get("peak_luminosity", 1e9))
    decay = float(params.get("decay_rate", 0.05))
    days = float(params.get("days", 200.0))
    n = 80
    points = []
    for i in range(n):
        t = days * i / (n - 1)
        if t <= 20.0:
            lum = peak_lum * (t / 20.0) ** 2.0
        else:
            lum = peak_lum * math.exp(-decay * (t - 20.0))
        points.append({"t_days": t, "luminosity": lum})
    return points, _series_meta("时间 (天)", [{"key": "luminosity", "label": "光度（相对）", "unit": "1"}])


# ---------------------------------------------------------------- 第二十五轮扩充：心理学决策

def adapter_prospect_theory(params: dict):
    """前景理论：价值函数 S 形曲线。"""
    alpha = float(params.get("alpha", 0.88))
    lambda_loss = float(params.get("loss_aversion", 2.25))
    x_min = float(params.get("outcome_min", -100.0))
    x_max = float(params.get("outcome_max", 100.0))
    n = 80
    points = []
    for i in range(n):
        x = x_min + (x_max - x_min) * i / (n - 1)
        if x >= 0:
            v = x ** alpha
        else:
            v = -lambda_loss * ((-x) ** alpha)
        points.append({"outcome": x, "subjective_value": v})
    return points, _series_meta("结果 x", [{"key": "subjective_value", "label": "主观价值 v(x)", "unit": "1"}])


def adapter_probability_weighting(params: dict):
    """概率加权函数：小概率被高估。"""
    gamma = float(params.get("weight_gamma", 0.65))
    n = 80
    points = []
    for i in range(n):
        p = 0.001 + 0.998 * i / (n - 1)
        w = p ** gamma / ((p ** gamma + (1.0 - p) ** gamma) ** (1.0 / gamma))
        points.append({"probability": p, "weighted": w, "linear": p})
    return points, _series_meta("客观概率 p", [
        {"key": "weighted", "label": "决策权重 w(p)", "unit": "1"},
        {"key": "linear", "label": "线性基准", "unit": "1"},
    ])


def adapter_loss_aversion(params: dict):
    """损失厌恶：接受对称赌博的比例随损失厌恶系数下降。"""
    lambda_min = float(params.get("lambda_min", 1.0))
    lambda_max = float(params.get("lambda_max", 4.0))
    gain = float(params.get("gain_amount", 100.0))
    n = 60
    points = []
    for i in range(n):
        lam = lambda_min + (lambda_max - lambda_min) * i / (n - 1)
        accept = 1.0 / (1.0 + math.exp(0.8 * (lam - 2.25)))
        points.append({"loss_aversion": lam, "acceptance_rate": accept})
    return points, _series_meta("损失厌恶系数 λ", [{"key": "acceptance_rate", "label": "接受赌博比例", "unit": "1"}])


def adapter_delay_discounting(params: dict):
    """延迟折扣：主观价值=1/(1+k·d)。"""
    k = float(params.get("discount_rate", 0.05))
    delay_max = float(params.get("delay_max_days", 365.0))
    n = 60
    points = []
    for i in range(n):
        d = delay_max * i / (n - 1)
        value = 1.0 / (1.0 + k * d)
        points.append({"delay_days": d, "subjective_value": value})
    return points, _series_meta("延迟天数", [{"key": "subjective_value", "label": "主观价值", "unit": "1"}])


def adapter_weber_fechner(params: dict):
    """韦伯-费希纳定律：感知强度∝ln(S)。"""
    s_min = float(params.get("stimulus_min", 1.0))
    s_max = float(params.get("stimulus_max", 1000.0))
    k = float(params.get("k_constant", 10.0))
    n = 60
    points = []
    for i in range(n):
        ratio = float(i) / (n - 1)
        s = s_min * (s_max / s_min) ** ratio
        perception = k * math.log(s)
        points.append({"stimulus": s, "perception": perception})
    return points, _series_meta("刺激强度 S", [{"key": "perception", "label": "感知强度", "unit": "1"}])


def adapter_stevens_power_law(params: dict):
    """史蒂文斯幂定律：ψ=k·S^m。"""
    s_max = float(params.get("stimulus_max", 100.0))
    m = float(params.get("exponent", 0.5))
    k = float(params.get("k_constant", 2.0))
    n = 60
    points = []
    for i in range(n):
        s = s_max * i / (n - 1)
        psi = k * (s ** m)
        points.append({"stimulus": s, "perception": psi})
    return points, _series_meta("刺激强度 S", [{"key": "perception", "label": "感知强度 ψ", "unit": "1"}])


def adapter_ebbinghaus_forgetting(params: dict):
    """艾宾浩斯遗忘曲线：保持率=e^(-t/S)。"""
    strength = float(params.get("memory_strength", 10.0))
    days = float(params.get("days", 30.0))
    n = 80
    points = []
    for i in range(n):
        t = days * i / (n - 1)
        retention = math.exp(-t / strength)
        points.append({"t_days": t, "retention": retention})
    return points, _series_meta("时间 (天)", [{"key": "retention", "label": "记忆保持率", "unit": "1"}])


def adapter_learning_curve(params: dict):
    """学习曲线：绩效随练习次数幂律提升。"""
    trials = int(params.get("trials", 50))
    improvement = float(params.get("learning_rate", 0.3))
    asymptote = float(params.get("asymptote", 100.0))
    points = []
    for t in range(1, trials + 1):
        performance = asymptote * (1.0 - math.exp(-improvement * t))
        points.append({"trial": t, "performance": performance})
    return points, _series_meta("练习次数", [{"key": "performance", "label": "绩效水平", "unit": "1"}])


def adapter_signal_detection(params: dict):
    """信号检测论 ROC 曲线：不同 d' 的命中率-虚报率。"""
    d_prime = float(params.get("d_prime", 1.5))
    n = 80
    points = []
    for i in range(n):
        criterion = -3.0 + 6.0 * i / (n - 1)
        false_alarm = 1.0 - _norm_cdf(criterion)
        hit = 1.0 - _norm_cdf(criterion - d_prime)
        points.append({"false_alarm_rate": false_alarm, "hit_rate": hit})
    return points, _series_meta("虚报率", [{"key": "hit_rate", "label": "命中率", "unit": "1"}])


def adapter_anchoring_effect(params: dict):
    """锚定效应：估计值被锚点拉向锚点。"""
    anchor_min = float(params.get("anchor_min", 0.0))
    anchor_max = float(params.get("anchor_max", 200.0))
    true_value = float(params.get("true_value", 100.0))
    weight = float(params.get("anchor_weight", 0.5))
    n = 60
    points = []
    for i in range(n):
        anchor = anchor_min + (anchor_max - anchor_min) * i / (n - 1)
        estimate = weight * anchor + (1.0 - weight) * true_value
        points.append({"anchor": anchor, "estimate": estimate, "true_value": true_value})
    return points, _series_meta("锚点值", [
        {"key": "estimate", "label": "估计值", "unit": "1"},
        {"key": "true_value", "label": "真实值", "unit": "1"},
    ])


def adapter_cognitive_load(params: dict):
    """认知负荷：绩效随任务难度下降。"""
    load_max = float(params.get("load_max", 10.0))
    capacity = float(params.get("capacity", 5.0))
    n = 60
    points = []
    for i in range(n):
        load = load_max * i / (n - 1)
        performance = 1.0 / (1.0 + math.exp(0.8 * (load - capacity)))
        points.append({"cognitive_load": load, "performance": performance})
    return points, _series_meta("认知负荷", [{"key": "performance", "label": "绩效水平", "unit": "1"}])


def adapter_risk_perception(params: dict):
    """风险感知：感知风险∝实际风险^α。"""
    actual_min = float(params.get("actual_min", 0.1))
    actual_max = float(params.get("actual_max", 10.0))
    alpha = float(params.get("alpha", 0.7))
    n = 60
    points = []
    for i in range(n):
        actual = actual_min + (actual_max - actual_min) * i / (n - 1)
        perceived = actual ** alpha
        points.append({"actual_risk": actual, "perceived_risk": perceived})
    return points, _series_meta("实际风险", [{"key": "perceived_risk", "label": "感知风险", "unit": "1"}])


def adapter_framing_effect(params: dict):
    """框架效应：同一问题不同表述影响选择。"""
    gain_share = float(params.get("gain_frame_share", 0.72))
    loss_share = float(params.get("loss_frame_share", 0.28))
    n = 60
    points = []
    for i in range(n):
        x = float(i) / (n - 1)
        choice_gain = gain_share
        choice_loss = loss_share
        points.append({"scenario": x, "gain_frame": choice_gain, "loss_frame": choice_loss})
    return points, _series_meta("场景", [
        {"key": "gain_frame", "label": "收益框架选择率", "unit": "1"},
        {"key": "loss_frame", "label": "损失框架选择率", "unit": "1"},
    ])


def adapter_stroop_effect(params: dict):
    """斯特鲁普效应：干扰程度→反应时。"""
    interference_max = float(params.get("interference_max", 100.0))
    base_rt = float(params.get("base_reaction_time", 400.0))
    n = 60
    points = []
    for i in range(n):
        interference = interference_max * i / (n - 1)
        rt = base_rt + 2.5 * interference
        points.append({"interference": interference, "reaction_time_ms": rt})
    return points, _series_meta("干扰程度 (%)", [{"key": "reaction_time_ms", "label": "反应时 (ms)", "unit": "ms"}])


def adapter_working_memory(params: dict):
    """工作记忆容量：回忆准确率随列表长度下降。"""
    list_max = float(params.get("list_max", 15.0))
    capacity = float(params.get("capacity", 7.0))
    n = 60
    points = []
    for i in range(n):
        length = 1.0 + (list_max - 1.0) * i / (n - 1)
        accuracy = 1.0 / (1.0 + math.exp(0.6 * (length - capacity)))
        points.append({"list_length": length, "recall_accuracy": accuracy})
    return points, _series_meta("列表长度", [{"key": "recall_accuracy", "label": "回忆准确率", "unit": "1"}])


def adapter_emotional_contagion(params: dict):
    """情绪传染：积极情绪比例演化。"""
    transmission = float(params.get("transmission_rate", 0.3))
    initial = float(params.get("initial_positive", 0.1))
    steps = int(params.get("steps", 50))
    pos = initial
    points = []
    for t in range(steps + 1):
        points.append({"step": t, "positive_fraction": pos})
        pos += transmission * pos * (1.0 - pos)
    return points, _series_meta("时间步", [{"key": "positive_fraction", "label": "积极情绪比例", "unit": "1"}])


STANDALONE = {
    "climate_balance": adapter_climate_balance,
    "ecosystem_logistic": adapter_ecosystem_logistic,
    "fluid_pipe": adapter_fluid_pipe,
    "aero_liftdrag": adapter_aero_liftdrag,
    "circuit_rc": adapter_circuit_rc,
    "hohmann_transfer": adapter_hohmann_transfer,
    "rocket_equation": adapter_rocket_equation,
    "entry_heating": adapter_entry_heating,
    "greenhouse_forcing": adapter_greenhouse_forcing,
    "cloud_albedo": adapter_cloud_albedo,
    "enso_recharge": adapter_enso_recharge,
    "cyclone_mpi": adapter_cyclone_mpi,
    "sea_level_rise": adapter_sea_level_rise,
    "lotka_volterra": adapter_lotka_volterra,
    "competition_two": adapter_competition_two,
    "sir_epidemic": adapter_sir_epidemic,
    "trophic_pyramid": adapter_trophic_pyramid,
    "reynolds_number": adapter_reynolds_number,
    "bernoulli_flow": adapter_bernoulli_flow,
    "boundary_layer": adapter_boundary_layer,
    "darcy_friction": adapter_darcy_friction,
    "cylinder_drag": adapter_cylinder_drag,
    "isa_atmosphere": adapter_isa_atmosphere,
    "induced_drag": adapter_induced_drag,
    "mach_number": adapter_mach_number,
    "rl_charge": adapter_rl_charge,
    "rlc_oscillation": adapter_rlc_oscillation,
    "ac_impedance": adapter_ac_impedance,
    "lowpass_filter": adapter_lowpass_filter,
    "kepler_third_law": adapter_kepler_third_law,
    "escape_velocity": adapter_escape_velocity,
    "hydrological_cycle": adapter_hydrological_cycle,
    "ocean_acidification": adapter_ocean_acidification,
    "island_biogeography": adapter_island_biogeography,
    "metapopulation": adapter_metapopulation,
    "stokes_settling": adapter_stokes_settling,
    "open_channel_flow": adapter_open_channel_flow,
    "glide_ratio": adapter_glide_ratio,
    "wind_turbine_power": adapter_wind_turbine_power,
    "voltage_divider": adapter_voltage_divider,
    "diode_iv": adapter_diode_iv,
    "sun_sync_inclination": adapter_sun_sync_inclination,
    "coverage_swath": adapter_coverage_swath,
    "deorbit_time": adapter_deorbit_time,
    "carbon_cycle_box": adapter_carbon_cycle_box,
    "ice_albedo_feedback": adapter_ice_albedo_feedback,
    "urban_heat_island": adapter_urban_heat_island,
    "allee_effect": adapter_allee_effect,
    "food_chain_3": adapter_food_chain_3,
    "shannon_index": adapter_shannon_index,
    "couette_flow": adapter_couette_flow,
    "hydraulic_jump": adapter_hydraulic_jump,
    "porous_media": adapter_porous_media,
    "stall_speed": adapter_stall_speed,
    "propeller_thrust": adapter_propeller_thrust,
    "parachute_descent": adapter_parachute_descent,
    "pitot_static": adapter_pitot_static,
    "wheatstone_bridge": adapter_wheatstone_bridge,
    "opamp_gain": adapter_opamp_gain,
    "transformer": adapter_transformer,
    "species_competition": adapter_species_competition,
    "ideal_gas_law": adapter_ideal_gas_law,
    "carnot_efficiency": adapter_carnot_efficiency,
    "otto_cycle": adapter_otto_cycle,
    "rankine_efficiency": adapter_rankine_efficiency,
    "heat_conduction": adapter_heat_conduction,
    "newton_cooling": adapter_newton_cooling,
    "stefan_boltzmann": adapter_stefan_boltzmann,
    "entropy_change": adapter_entropy_change,
    "clausius_clapeyron": adapter_clausius_clapeyron,
    "adiabatic_process": adapter_adiabatic_process,
    "van_der_waals": adapter_van_der_waals,
    "thermal_expansion": adapter_thermal_expansion,
    "heat_exchanger_ntu": adapter_heat_exchanger_ntu,
    "exergy_efficiency": adapter_exergy_efficiency,
    "thermal_resistance": adapter_thermal_resistance,
    "binomial_distribution": adapter_binomial_distribution,
    "poisson_distribution": adapter_poisson_distribution,
    "normal_distribution": adapter_normal_distribution,
    "exponential_distribution": adapter_exponential_distribution,
    "central_limit_theorem": adapter_central_limit_theorem,
    "law_of_large_numbers": adapter_law_of_large_numbers,
    "confidence_interval": adapter_confidence_interval,
    "hypothesis_test": adapter_hypothesis_test,
    "monte_carlo_pi": adapter_monte_carlo_pi,
    "linear_regression": adapter_linear_regression,
    "correlation_coefficient": adapter_correlation_coefficient,
    "chi_square_pdf": adapter_chi_square_pdf,
    "t_distribution": adapter_t_distribution,
    "bayes_theorem": adapter_bayes_theorem,
    "random_walk": adapter_random_walk,
    "erdos_renyi_giant": adapter_erdos_renyi_giant,
    "watts_strogatz": adapter_watts_strogatz,
    "barabasi_scale_free": adapter_barabasi_scale_free,
    "hub_growth": adapter_hub_growth,
    "erdos_renyi_connectivity": adapter_erdos_renyi_connectivity,
    "sir_on_network": adapter_sir_on_network,
    "network_diameter": adapter_network_diameter,
    "clustering_coefficient": adapter_clustering_coefficient,
    "small_world_path": adapter_small_world_path,
    "percolation_transition": adapter_percolation_transition,
    "centrality_measures": adapter_centrality_measures,
    "community_modularity": adapter_community_modularity,
    "network_robustness": adapter_network_robustness,
    "six_degrees": adapter_six_degrees,
    "erdos_renyi_degree": adapter_erdos_renyi_degree,
    "linear_programming": adapter_linear_programming,
    "transportation_problem": adapter_transportation_problem,
    "assignment_problem": adapter_assignment_problem,
    "queueing_mm1": adapter_queueing_mm1,
    "queueing_mmc": adapter_queueing_mmc,
    "inventory_eoq": adapter_inventory_eoq,
    "newsvendor": adapter_newsvendor,
    "shortest_path": adapter_shortest_path,
    "knapsack": adapter_knapsack,
    "traveling_salesman": adapter_traveling_salesman,
    "critical_path": adapter_critical_path,
    "decision_tree": adapter_decision_tree,
    "markov_chain": adapter_markov_chain,
    "forecasting_moving_avg": adapter_forecasting_moving_avg,
    "game_saddle": adapter_game_saddle,
    "reaction_rate_first": adapter_reaction_rate_first,
    "reaction_rate_second": adapter_reaction_rate_second,
    "arrhenius": adapter_arrhenius,
    "equilibrium_constant": adapter_equilibrium_constant,
    "ph_calculation": adapter_ph_calculation,
    "acid_base_titration": adapter_acid_base_titration,
    "buffer_capacity": adapter_buffer_capacity,
    "solubility_product": adapter_solubility_product,
    "partial_pressure": adapter_partial_pressure,
    "lechatelier_equilibrium": adapter_lechatelier_equilibrium,
    "electrolysis_faraday": adapter_electrolysis_faraday,
    "nernst_equation": adapter_nernst_equation,
    "michaelis_menten": adapter_michaelis_menten,
    "radioactive_decay": adapter_radioactive_decay,
    "combustion_enthalpy": adapter_combustion_enthalpy,
    "coulomb_law": adapter_coulomb_law,
    "electric_field_point": adapter_electric_field_point,
    "electric_potential": adapter_electric_potential,
    "parallel_plate_capacitor": adapter_parallel_plate_capacitor,
    "capacitor_energy": adapter_capacitor_energy,
    "resistivity_ohm": adapter_resistivity_ohm,
    "lorentz_force": adapter_lorentz_force,
    "biot_savart": adapter_biot_savart,
    "solenoid_field": adapter_solenoid_field,
    "faraday_induction": adapter_faraday_induction,
    "skin_effect": adapter_skin_effect,
    "wave_impedance": adapter_wave_impedance,
    "transmission_wavelength": adapter_transmission_wavelength,
    "magnetic_dipole": adapter_magnetic_dipole,
    "hall_effect": adapter_hall_effect,
    "snell_law": adapter_snell_law,
    "critical_angle": adapter_critical_angle,
    "lens_equation": adapter_lens_equation,
    "magnification": adapter_magnification,
    "thin_film_interference": adapter_thin_film_interference,
    "single_slit_diffraction": adapter_single_slit_diffraction,
    "diffraction_grating": adapter_diffraction_grating,
    "young_double_slit": adapter_young_double_slit,
    "brewster_angle": adapter_brewster_angle,
    "fresnel_reflectance": adapter_fresnel_reflectance,
    "optical_fiber_na": adapter_optical_fiber_na,
    "doppler_shift_light": adapter_doppler_shift_light,
    "planck_curve": adapter_planck_curve,
    "rayleigh_scattering": adapter_rayleigh_scattering,
    "fabry_perot": adapter_fabry_perot,
    "sound_speed": adapter_sound_speed,
    "doppler_effect": adapter_doppler_effect,
    "sound_pressure_level": adapter_sound_pressure_level,
    "standing_wave_tube": adapter_standing_wave_tube,
    "organ_pipe": adapter_organ_pipe,
    "string_frequency": adapter_string_frequency,
    "wave_intensity": adapter_wave_intensity,
    "acoustic_impedance": adapter_acoustic_impedance,
    "reverberation_time": adapter_reverberation_time,
    "helmholtz_resonator": adapter_helmholtz_resonator,
    "beat_frequency": adapter_beat_frequency,
    "decibel_addition": adapter_decibel_addition,
    "threshold_of_hearing": adapter_threshold_of_hearing,
    "air_attenuation": adapter_air_attenuation,
    "sonar_echo": adapter_sonar_echo,
    "hooke_law": adapter_hooke_law,
    "axial_deformation": adapter_axial_deformation,
    "beam_bending": adapter_beam_bending,
    "cantilever_deflection": adapter_cantilever_deflection,
    "buckling_euler": adapter_buckling_euler,
    "shear_stress": adapter_shear_stress,
    "torsion_shaft": adapter_torsion_shaft,
    "bending_stress": adapter_bending_stress,
    "mohr_circle": adapter_mohr_circle,
    "pressure_vessel": adapter_pressure_vessel,
    "spring_energy": adapter_spring_energy,
    "natural_frequency": adapter_natural_frequency,
    "thermal_stress": adapter_thermal_stress,
    "fatigue_sn_curve": adapter_fatigue_sn_curve,
    "von_mises_yield": adapter_von_mises_yield,
    "mixture_density": adapter_mixture_density,
    "composite_modulus": adapter_composite_modulus,
    "hall_petch": adapter_hall_petch,
    "fick_diffusion": adapter_fick_diffusion,
    "gibbs_phase_rule": adapter_gibbs_phase_rule,
    "lever_rule": adapter_lever_rule,
    "crystal_density": adapter_crystal_density,
    "thermal_diffusivity": adapter_thermal_diffusivity,
    "creep_rate": adapter_creep_rate,
    "ductile_brittle": adapter_ductile_brittle,
    "oxidation_growth": adapter_oxidation_growth,
    "intrinsic_carrier": adapter_intrinsic_carrier,
    "avrami_transformation": adapter_avrami_transformation,
    "grain_growth": adapter_grain_growth,
    "specific_strength": adapter_specific_strength,
    "step_response_first": adapter_step_response_first,
    "impulse_response_first": adapter_impulse_response_first,
    "step_response_second": adapter_step_response_second,
    "overshoot_vs_damping": adapter_overshoot_vs_damping,
    "pid_controller": adapter_pid_controller,
    "root_locus": adapter_root_locus,
    "bode_first": adapter_bode_first,
    "bode_second": adapter_bode_second,
    "nyquist_plot": adapter_nyquist_plot,
    "stability_margin": adapter_stability_margin,
    "lead_compensator": adapter_lead_compensator,
    "state_space_sim": adapter_state_space_sim,
    "lqr_control": adapter_lqr_control,
    "observer_estimation": adapter_observer_estimation,
    "integral_windup": adapter_integral_windup,
    "sine_waveform": adapter_sine_waveform,
    "fourier_square_wave": adapter_fourier_square_wave,
    "fft_spectrum": adapter_fft_spectrum,
    "amplitude_modulation": adapter_amplitude_modulation,
    "frequency_modulation": adapter_frequency_modulation,
    "sampling_theorem": adapter_sampling_theorem,
    "butterworth_filter": adapter_butterworth_filter,
    "convolution_demo": adapter_convolution_demo,
    "window_functions": adapter_window_functions,
    "cross_correlation": adapter_cross_correlation,
    "moving_average_fir": adapter_moving_average_fir,
    "short_time_energy": adapter_short_time_energy,
    "noise_filtering": adapter_noise_filtering,
    "dft_basics": adapter_dft_basics,
    "nyquist_alias": adapter_nyquist_alias,
    "quantization_noise": adapter_quantization_noise,
    "photoelectric_effect": adapter_photoelectric_effect,
    "de_broglie_wavelength": adapter_de_broglie_wavelength,
    "uncertainty_principle": adapter_uncertainty_principle,
    "particle_in_box": adapter_particle_in_box,
    "hydrogen_spectrum": adapter_hydrogen_spectrum,
    "wien_displacement": adapter_wien_displacement,
    "quantum_tunneling": adapter_quantum_tunneling,
    "harmonic_oscillator": adapter_harmonic_oscillator,
    "wave_packet": adapter_wave_packet,
    "harmonic_wavefunction": adapter_harmonic_wavefunction,
    "hydrogen_wavefunction": adapter_hydrogen_wavefunction,
    "rabi_oscillation": adapter_rabi_oscillation,
    "bell_correlation": adapter_bell_correlation,
    "fermi_dirac": adapter_fermi_dirac,
    "bose_einstein": adapter_bose_einstein,
    "compton_scattering": adapter_compton_scattering,
    "zeeman_effect": adapter_zeeman_effect,
    "photon_number_density": adapter_photon_number_density,
    "gravity_model": adapter_gravity_model,
    "push_pull_factors": adapter_push_pull_factors,
    "urbanization_curve": adapter_urbanization_curve,
    "rural_urban_migration": adapter_rural_urban_migration,
    "migration_network": adapter_migration_network,
    "distance_decay": adapter_distance_decay,
    "chain_migration": adapter_chain_migration,
    "brain_drain": adapter_brain_drain,
    "refugee_movement": adapter_refugee_movement,
    "interprovincial_migration": adapter_interprovincial_migration,
    "age_migration_profile": adapter_age_migration_profile,
    "step_migration": adapter_step_migration,
    "diaspora_growth": adapter_diaspora_growth,
    "return_migration": adapter_return_migration,
    "climate_migration": adapter_climate_migration,
    "assimilation_model": adapter_assimilation_model,
    "prisoners_dilemma": adapter_prisoners_dilemma,
    "mixed_strategy": adapter_mixed_strategy,
    "chicken_game": adapter_chicken_game,
    "stag_hunt": adapter_stag_hunt,
    "battle_of_sexes": adapter_battle_of_sexes,
    "ultimatum_game": adapter_ultimatum_game,
    "dictator_game": adapter_dictator_game,
    "public_goods_game": adapter_public_goods_game,
    "iterated_pd": adapter_iterated_pd,
    "replicator_dynamics": adapter_replicator_dynamics,
    "hawk_dove": adapter_hawk_dove,
    "coordination_network": adapter_coordination_network,
    "auction_first_price": adapter_auction_first_price,
    "auction_second_price": adapter_auction_second_price,
    "signaling_game": adapter_signaling_game,
    "supply_demand": adapter_supply_demand,
    "price_elasticity": adapter_price_elasticity,
    "cobweb_model": adapter_cobweb_model,
    "solow_growth": adapter_solow_growth,
    "keynesian_multiplier": adapter_keynesian_multiplier,
    "is_curve": adapter_is_curve,
    "phillips_curve": adapter_phillips_curve,
    "okun_law": adapter_okun_law,
    "utility_maximization": adapter_utility_maximization,
    "indifference_curve": adapter_indifference_curve,
    "lorenz_curve": adapter_lorenz_curve,
    "compound_interest": adapter_compound_interest,
    "net_present_value": adapter_net_present_value,
    "cost_curves": adapter_cost_curves,
    "monopoly_markup": adapter_monopoly_markup,
    "pigou_tax": adapter_pigou_tax,
    "ppp_exchange": adapter_ppp_exchange,
    "opinion_dynamics": adapter_opinion_dynamics,
    "threshold_contagion": adapter_threshold_contagion,
    "diffusion_of_innovation": adapter_diffusion_of_innovation,
    "social_influence": adapter_social_influence,
    "segregation_model": adapter_segregation_model,
    "network_closure": adapter_network_closure,
    "status_hierarchy": adapter_status_hierarchy,
    "collective_action": adapter_collective_action,
    "rumor_spreading": adapter_rumor_spreading,
    "cultural_drift": adapter_cultural_drift,
    "trust_game": adapter_trust_game,
    "social_mobility": adapter_social_mobility,
    "crime_deterrence": adapter_crime_deterrence,
    "digital_divide": adapter_digital_divide,
    "household_size": adapter_household_size,
    "social_capital": adapter_social_capital,
    "greenshields_model": adapter_greenshields_model,
    "car_following": adapter_car_following,
    "traffic_fundamental": adapter_traffic_fundamental,
    "bottleneck_queue": adapter_bottleneck_queue,
    "trip_generation": adapter_trip_generation,
    "modal_split": adapter_modal_split,
    "braess_paradox": adapter_braess_paradox,
    "user_equilibrium": adapter_user_equilibrium,
    "transit_frequency": adapter_transit_frequency,
    "congestion_pricing": adapter_congestion_pricing,
    "parking_demand": adapter_parking_demand,
    "pedestrian_flow": adapter_pedestrian_flow,
    "signal_timing": adapter_signal_timing,
    "accident_risk": adapter_accident_risk,
    "last_mile_logistics": adapter_last_mile_logistics,
    "black_scholes": adapter_black_scholes,
    "option_payoff": adapter_option_payoff,
    "binomial_tree": adapter_binomial_tree,
    "portfolio_frontier": adapter_portfolio_frontier,
    "capm": adapter_capm,
    "bond_pricing": adapter_bond_pricing,
    "duration_convexity": adapter_duration_convexity,
    "annuity_pv": adapter_annuity_pv,
    "value_at_risk": adapter_value_at_risk,
    "sharpe_ratio": adapter_sharpe_ratio,
    "geometric_brownian": adapter_geometric_brownian,
    "monte_carlo_option": adapter_monte_carlo_option,
    "interest_rate_swap": adapter_interest_rate_swap,
    "loan_amortization": adapter_loan_amortization,
    "dividend_discount": adapter_dividend_discount,
    "credit_spread": adapter_credit_spread,
    "gutenberg_richter": adapter_gutenberg_richter,
    "richter_energy": adapter_richter_energy,
    "seismic_wave_speed": adapter_seismic_wave_speed,
    "ocean_floor_subsidence": adapter_ocean_floor_subsidence,
    "geothermal_gradient": adapter_geothermal_gradient,
    "groundwater_drawdown": adapter_groundwater_drawdown,
    "soil_erosion": adapter_soil_erosion,
    "chemical_weathering": adapter_chemical_weathering,
    "atmospheric_lapse": adapter_atmospheric_lapse,
    "peak_discharge": adapter_peak_discharge,
    "glacier_mass_balance": adapter_glacier_mass_balance,
    "isostatic_rebound": adapter_isostatic_rebound,
    "sediment_transport": adapter_sediment_transport,
    "aquifer_recharge": adapter_aquifer_recharge,
    "magma_cooling": adapter_magma_cooling,
    "isotope_fractionation": adapter_isotope_fractionation,
    "orbital_velocity": adapter_orbital_velocity,
    "hill_sphere": adapter_hill_sphere,
    "stellar_magnitude": adapter_stellar_magnitude,
    "parallax_distance": adapter_parallax_distance,
    "hr_main_sequence": adapter_hr_main_sequence,
    "stellar_lifetime": adapter_stellar_lifetime,
    "schwarzschild_radius": adapter_schwarzschild_radius,
    "hubble_law": adapter_hubble_law,
    "cosmological_redshift": adapter_cosmological_redshift,
    "scale_factor": adapter_scale_factor,
    "roche_limit": adapter_roche_limit,
    "tidal_force": adapter_tidal_force,
    "synodic_period": adapter_synodic_period,
    "habitable_zone": adapter_habitable_zone,
    "radial_velocity_method": adapter_radial_velocity_method,
    "supernova_light_curve": adapter_supernova_light_curve,
    "prospect_theory": adapter_prospect_theory,
    "probability_weighting": adapter_probability_weighting,
    "loss_aversion": adapter_loss_aversion,
    "delay_discounting": adapter_delay_discounting,
    "weber_fechner": adapter_weber_fechner,
    "stevens_power_law": adapter_stevens_power_law,
    "ebbinghaus_forgetting": adapter_ebbinghaus_forgetting,
    "learning_curve": adapter_learning_curve,
    "signal_detection": adapter_signal_detection,
    "anchoring_effect": adapter_anchoring_effect,
    "cognitive_load": adapter_cognitive_load,
    "risk_perception": adapter_risk_perception,
    "framing_effect": adapter_framing_effect,
    "stroop_effect": adapter_stroop_effect,
    "working_memory": adapter_working_memory,
    "emotional_contagion": adapter_emotional_contagion,
}


def mock_workflow(body: dict) -> dict:
    """Schema-compliant mock data (section 4) so UI curves can be built without GMAT."""
    params = body.get("parameters", {})
    gp = params.get("gmat_orbit", {})
    alt0 = float(gp.get("altitude_km", 550.0))
    epoch = _parse_iso(gp.get("epoch", "2026-12-03T00:00:00Z"))
    n = int(params.get("mock_points", 120))
    points = []
    for i in range(n):
        t_sec = i * 60.0
        dt = epoch + timedelta(seconds=t_sec)
        alt = alt0 + 8.0 * math.sin(2.0 * math.pi * i / n)
        rho = 2.3e-13 * math.exp((alt0 - alt) / 50.0) * (1.0 + 0.15 * math.sin(i * 0.7))
        v = 7.6e3
        drag = 0.5 * rho * 2.2 * 0.01 * v * v
        points.append({
            "t": dt.strftime("%Y-%m-%dT%H:%M:%SZ"),
            "x": 7.0e6 * math.cos(2.0 * math.pi * i / n),
            "y": 7.0e6 * math.sin(2.0 * math.pi * i / n),
            "z": 0.0,
            "vx": -v * math.sin(2.0 * math.pi * i / n),
            "vy": v * math.cos(2.0 * math.pi * i / n),
            "vz": 0.0,
            "alt_km": alt, "rho": rho, "drag_m_s2": drag,
        })
    alts = [p["alt_km"] for p in points]
    rhos = [p["rho"] for p in points]
    drags = [p["drag_m_s2"] for p in points]
    return {
        "status": "ok",
        "mock": True,
        "points": points,
        "x_label": "时间 (UTC)",
        "series": [
            {"key": "alt_km", "label": "高度 (公里)", "unit": "公里"},
            {"key": "rho", "label": "大气密度 (kg/m³)", "unit": "kg/m³"},
            {"key": "drag_m_s2", "label": "阻力加速度 (m/s²)", "unit": "m/s²"},
        ],
        "summary": {
            "point_count": len(points),
            "min_alt_km": round(min(alts), 3),
            "max_alt_km": round(max(alts), 3),
            "max_rho": max(rhos),
            "mean_rho": sum(rhos) / len(rhos),
            "max_drag_m_s2": max(drags),
        },
        "versions": {"gmat": "R2026a", "nrlmsise00": "0.1.2", "service": "0.2.0"},
    }


MODEL_CATEGORY = {m["model_id"]: m.get("category", "") for m in MODELS}

# ================= 通用自动关联引擎（单位族值传递） =================
# 同族单位 → 统一换算到 SI 基准的因子；温度带偏移特殊处理
UNIT_FAMILIES = {
    "temperature": ["K", "开尔文", "°C", "摄氏度", "摄氏度"],
    "length": ["m", "米", "km", "公里", "cm", "厘米", "mm", "毫米", "um", "μm", "微米", "nm", "纳米", "AU", "pc", "秒差距", "Mpc"],
    "velocity": ["m/s", "km/s", "km/h"],
    "mass": ["kg", "千克", "g", "克", "吨", "t", "M☉", "木星质量", "kg/mol"],
    "pressure": ["Pa", "帕斯卡", "kPa", "MPa", "bar"],
    "energy": ["J", "焦耳", "kJ", "eV", "电子伏特", "meV", "kWh"],
    "power": ["W", "瓦特", "kW"],
    "density": ["kg/m³", "g/cm³"],
    "time": ["s", "秒", "min", "分钟", "h", "小时", "d", "天", "年", "月", "天数", "小时"],
    "frequency": ["Hz", "赫兹", "kHz", "MHz"],
    "angle": ["度", "rad"],
    "volume": ["m³", "立方米", "L", "升", "ml", "毫升"],
    "area": ["m²", "平方米", "km²", "平方公里"],
    "force": ["N", "牛顿", "kN"],
    "stress": ["Pa", "MPa", "GPa"],
    "conductivity": ["W/(m·K)"],
    "viscosity": ["Pa·s"],
    "flow": ["m³/s", "L/min"],
    "electrical": ["V", "伏特", "A", "安培", "Ω", "欧姆", "F", "法拉", "H", "亨利"],
}

UNIT_FACTORS = {
    "temperature": {"K": 1.0, "开尔文": 1.0},
    "length": {"m": 1.0, "米": 1.0, "km": 1000.0, "公里": 1000.0, "cm": 0.01, "厘米": 0.01, "mm": 0.001, "毫米": 0.001, "um": 1e-6, "μm": 1e-6, "微米": 1e-6, "nm": 1e-9, "纳米": 1e-9, "AU": 1.495978707e11, "pc": 3.085677581e16, "秒差距": 3.085677581e16, "Mpc": 3.085677581e22},
    "velocity": {"m/s": 1.0, "km/s": 1000.0, "km/h": 0.2777778},
    "mass": {"kg": 1.0, "千克": 1.0, "g": 0.001, "克": 0.001, "吨": 1000.0, "t": 1000.0, "M☉": 1.98892e30, "木星质量": 1.89813e27, "kg/mol": 0.001},
    "pressure": {"Pa": 1.0, "帕斯卡": 1.0, "kPa": 1000.0, "MPa": 1e6, "bar": 1e5},
    "energy": {"J": 1.0, "焦耳": 1.0, "kJ": 1000.0, "eV": 1.602176634e-19, "电子伏特": 1.602176634e-19, "meV": 1.602176634e-22, "kWh": 3.6e6},
    "power": {"W": 1.0, "瓦特": 1.0, "kW": 1000.0},
    "density": {"kg/m³": 1.0, "g/cm³": 1000.0},
    "time": {"s": 1.0, "秒": 1.0, "min": 60.0, "分钟": 60.0, "h": 3600.0, "小时": 3600.0, "d": 86400.0, "天": 86400.0, "年": 31557600.0, "月": 2629800.0, "天数": 86400.0},
    "frequency": {"Hz": 1.0, "赫兹": 1.0, "kHz": 1000.0, "MHz": 1e6},
    "angle": {"度": 1.0, "rad": 57.29577951},
    "volume": {"m³": 1.0, "立方米": 1.0, "L": 0.001, "升": 0.001, "ml": 1e-6, "毫升": 1e-6},
    "area": {"m²": 1.0, "平方米": 1.0, "km²": 1e6, "平方公里": 1e6},
    "force": {"N": 1.0, "牛顿": 1.0, "kN": 1000.0},
    "stress": {"Pa": 1.0, "MPa": 1e6, "GPa": 1e9},
    "conductivity": {"W/(m·K)": 1.0},
    "viscosity": {"Pa·s": 1.0},
    "flow": {"m³/s": 1.0, "L/min": 1.66667e-5},
    "electrical": {"V": 1.0, "伏特": 1.0, "A": 1.0, "安培": 1.0, "Ω": 1.0, "欧姆": 1.0, "F": 1.0, "法拉": 1.0, "H": 1.0, "亨利": 1.0},
}

TEMP_OFFSET = {"°C", "摄氏度"}


def _family_of(unit: str) -> str:
    for fam, units in UNIT_FAMILIES.items():
        if unit in units:
            return fam
    return ""


def _convert_unit(value: float, from_unit: str, to_unit: str) -> float:
    fam = _family_of(from_unit)
    if fam == "" or _family_of(to_unit) != fam:
        return value
    if fam == "temperature":
        kelvin = value + 273.15 if from_unit in TEMP_OFFSET else value
        return kelvin - 273.15 if to_unit in TEMP_OFFSET else kelvin
    factor_from = UNIT_FACTORS[fam].get(from_unit)
    factor_to = UNIT_FACTORS[fam].get(to_unit)
    if factor_from is None or factor_to is None:
        return value
    return value * factor_from / factor_to


SYNONYMS = {
    "speed": ["velocity"], "velocity": ["speed"],
    "temp": ["temperature"], "temperature": ["temp"],
    "force": ["load"], "load": ["force"],
    "power": ["energy", "luminosity"], "luminosity": ["power"],
    "flow": ["discharge"], "discharge": ["flow"],
    "heat": ["thermal"], "thermal": ["heat"],
}


def _key_related(a: str, b: str) -> bool:
    if a == b or a in b or b in a:
        return True
    ta = [t for t in a.replace("_", " ").split() if len(t) >= 3]
    tb = [t for t in b.replace("_", " ").split() if len(t) >= 3]
    for x in ta:
        for y in tb:
            if x.startswith(y) or y.startswith(x):
                return True
            if x in SYNONYMS and y in SYNONYMS[x]:
                return True
    return False


def _auto_link_candidates() -> list:
    """扫描模型库：同物理量的输出-参数潜在关联（供联合仿真自动值传递）。"""
    links = []
    for src in MODELS:
        for out_key in src.get("outputs", []):
            for dst in MODELS:
                if src["model_id"] == dst["model_id"]:
                    continue
                for pkey, pspec in dst.get("inputs", {}).items():
                    fam = _family_of(str(pspec.get("unit", "")))
                    if fam == "":
                        continue
                    if _key_related(out_key, pkey):
                        links.append({
                            "source_model": src["model_id"], "source_output": out_key,
                            "target_model": dst["model_id"], "target_param": pkey,
                            "family": fam,
                        })
    return links


AUTO_LINKS = _auto_link_candidates()
# 每组：source 模型输出的统计量 → 线性变换 → 目标模型的参数
# transform: target_effective = target_base + scale * (source_stat - ref) + offset
COUPLINGS = [
    {"id": "climate_ecosystem", "name": "气候→生态", "desc": "全球温度上升改变种群增长率（全球变化生物学）",
     "source": {"model": "climate_balance", "output": "temperature_K", "stat": "mean"},
     "target": {"model": "ecosystem_logistic", "param": "growth_rate"}, "scale": 0.0012, "ref": 288.0, "offset": 0.0},
    {"id": "ecosystem_climate", "name": "生态→气候", "desc": "植被生物量作为碳汇调节温室强迫（陆地碳循环反馈）",
     "source": {"model": "ecosystem_logistic", "output": "population", "stat": "last"},
     "target": {"model": "climate_balance", "param": "greenhouse_forcing"}, "scale": -0.02, "ref": 50.0, "offset": 0.0},
    {"id": "climate_migration", "name": "气候→人口迁移", "desc": "升温加剧气候移民（IPCC 气候移民评估）",
     "source": {"model": "climate_balance", "output": "temperature_K", "stat": "mean"},
     "target": {"model": "climate_migration", "param": "sensitivity"}, "scale": 0.03, "ref": 288.0, "offset": 0.0},
    {"id": "ecology_migration", "name": "生态→人口迁移", "desc": "资源承载力下降推动乡村人口外流（环境退化移民）",
     "source": {"model": "ecosystem_logistic", "output": "population", "stat": "last"},
     "target": {"model": "rural_urban_migration", "param": "migration_rate"}, "scale": 0.0002, "ref": 50.0, "offset": 0.0},
    {"id": "economy_transport", "name": "经济→交通", "desc": "经济产出带动出行需求（出行需求收入弹性）",
     "source": {"model": "is_curve", "output": "output", "stat": "mean"},
     "target": {"model": "trip_generation", "param": "trip_rate"}, "scale": 0.004, "ref": 300.0, "offset": 0.0},
    {"id": "economy_migration", "name": "经济→人口迁移", "desc": "经济差距强化劳动力迁移推力（劳动力流动理论）",
     "source": {"model": "is_curve", "output": "output", "stat": "mean"},
     "target": {"model": "push_pull_factors", "param": "wage_gap_max"}, "scale": 0.02, "ref": 300.0, "offset": 0.0},
    {"id": "transport_climate", "name": "交通→气候", "desc": "出行量增长带来排放与温室强迫（交通碳排放核算）",
     "source": {"model": "trip_generation", "output": "daily_trips", "stat": "mean"},
     "target": {"model": "climate_balance", "param": "greenhouse_forcing"}, "scale": 0.001, "ref": 5000.0, "offset": 0.0},
    {"id": "game_society", "name": "博弈→社会", "desc": "合作演化水平降低集体行动参与成本（演化博弈与集体行动）",
     "source": {"model": "replicator_dynamics", "output": "cooperator_fraction", "stat": "last"},
     "target": {"model": "collective_action", "param": "participation_cost"}, "scale": -0.2, "ref": 0.5, "offset": 0.0},
    {"id": "network_rumor", "name": "网络→社会", "desc": "网络连通性加速谣言传播（信息扩散网络结构效应）",
     "source": {"model": "erdos_renyi_giant", "output": "giant_fraction", "stat": "mean"},
     "target": {"model": "rumor_spreading", "param": "spread_rate"}, "scale": 0.4, "ref": 0.5, "offset": 0.0},
    {"id": "energy_climate", "name": "热力学→气候", "desc": "热机效率提升降低排放强度（能源效率-排放耦合）",
     "source": {"model": "carnot_efficiency", "output": "efficiency", "stat": "mean"},
     "target": {"model": "climate_balance", "param": "greenhouse_forcing"}, "scale": -250.0, "ref": 0.5, "offset": 0.0},
    {"id": "finance_economy", "name": "金融→经济", "desc": "信用利差走阔抑制企业投资（金融加速器机制）",
     "source": {"model": "credit_spread", "output": "credit_spread", "stat": "mean"},
     "target": {"model": "is_curve", "param": "autonomous_spending"}, "scale": -800.0, "ref": 0.06, "offset": 0.0},
    {"id": "economy_finance", "name": "经济→金融", "desc": "经济过热推升浮动利率（泰勒规则思想）",
     "source": {"model": "is_curve", "output": "output", "stat": "mean"},
     "target": {"model": "interest_rate_swap", "param": "floating_rate"}, "scale": 0.0001, "ref": 300.0, "offset": 0.0},
    {"id": "aero_structure", "name": "空气动力→结构", "desc": "风荷载功率转化为结构载荷（风工程结构设计）",
     "source": {"model": "wind_turbine_power", "output": "power_kw", "stat": "mean"},
     "target": {"model": "beam_bending", "param": "load_max_kN"}, "scale": 0.01, "ref": 500.0, "offset": 0.0},
    {"id": "psychology_game", "name": "心理→博弈", "desc": "损失厌恶程度改变讨价还价接受阈值（行为博弈论）",
     "source": {"model": "loss_aversion", "output": "acceptance_rate", "stat": "mean"},
     "target": {"model": "ultimatum_game", "param": "threshold_max"}, "scale": 0.5, "ref": 0.5, "offset": 0.0},
    {"id": "psychology_transport", "name": "心理→交通", "desc": "认知负荷升高放大速度事故风险（驾驶分心研究）",
     "source": {"model": "cognitive_load", "output": "performance", "stat": "mean"},
     "target": {"model": "accident_risk", "param": "power_exponent"}, "scale": -2.0, "ref": 0.6, "offset": 0.0},
    {"id": "signal_control", "name": "信号→控制", "desc": "滤波信噪比决定控制器可用增益（噪声受限控制）",
     "source": {"model": "noise_filtering", "output": "output_snr_db", "stat": "mean"},
     "target": {"model": "pid_controller", "param": "kp"}, "scale": 0.15, "ref": 20.0, "offset": 0.0},
    {"id": "erosion_refugee", "name": "地科→社会", "desc": "土壤侵蚀恶化推动流离失所（环境冲突研究）",
     "source": {"model": "soil_erosion", "output": "erosion_rate", "stat": "mean"},
     "target": {"model": "refugee_movement", "param": "crisis_max"}, "scale": 0.05, "ref": 30.0, "offset": 0.0},
    {"id": "material_structure", "name": "材料→结构", "desc": "细晶强化提升结构屈服判据（材料-结构一体化设计）",
     "source": {"model": "hall_petch", "output": "yield_strength_MPa", "stat": "mean"},
     "target": {"model": "von_mises_yield", "param": "yield_strength_MPa"}, "scale": 0.8, "ref": 200.0, "offset": 0.0},
    {"id": "queue_transit", "name": "运筹→交通", "desc": "排队等待时间决定公交发车策略（排队论服务设计）",
     "source": {"model": "queueing_mm1", "output": "avg_wait_time", "stat": "mean"},
     "target": {"model": "transit_frequency", "param": "headway_max_min"}, "scale": 1.5, "ref": 1.0, "offset": 0.0},
    {"id": "climate_energy", "name": "气候→热力学", "desc": "气候变暖抬升冷源温度降低循环效率（热环境对发电影响）",
     "source": {"model": "climate_balance", "output": "temperature_K", "stat": "mean"},
     "target": {"model": "carnot_efficiency", "param": "cold_max_K"}, "scale": 1.5, "ref": 288.0, "offset": 0.0},
    {"id": "hohmann_rocket", "name": "航天→航天推进", "desc": "变轨速度需求决定所需推进剂质量比（轨道机动-推进剂预算）",
     "source": {"model": "hohmann_transfer", "output": "delta_v_kms", "stat": "mean"},
     "target": {"model": "rocket_equation", "param": "mass_ratio_max"}, "scale": 1.0, "ref": 5.0, "offset": 0.0},
    {"id": "entry_thermal", "name": "航天→热力学", "desc": "再入热流峰值决定热防护结构温差（热防护系统设计）",
     "source": {"model": "entry_heating", "output": "heat_flux_W_m2", "stat": "max"},
     "target": {"model": "heat_conduction", "param": "temp_diff_max_K"}, "scale": 0.15, "ref": 100.0, "offset": 0.0},
    {"id": "rocket_mach", "name": "航天→空气动力", "desc": "火箭速度增量对应高超声速飞行工况（推进-气动一体化）",
     "source": {"model": "rocket_equation", "output": "delta_v_kms", "stat": "max"},
     "target": {"model": "mach_number", "param": "true_airspeed_m_s"}, "scale": 500.0, "ref": 5.0, "offset": 0.0},
    {"id": "atmosphere_deorbit", "name": "空气动力→航天", "desc": "大气密度剖面决定轨道衰减有效阻力系数（大气-轨道衰减）",
     "source": {"model": "isa_atmosphere", "output": "density_kg_m3", "stat": "mean"},
     "target": {"model": "deorbit_time", "param": "drag_coefficient"}, "scale": 1.0, "ref": 0.5, "offset": 0.0},
    {"id": "mach_entry", "name": "空气动力→航天", "desc": "高马赫数工况对应再入速度（高超声速再入分析）",
     "source": {"model": "mach_number", "output": "mach", "stat": "max"},
     "target": {"model": "entry_heating", "param": "velocity_km_s"}, "scale": 2.5, "ref": 2.0, "offset": 0.0},
    {"id": "turbulence_heat", "name": "流体→热力学", "desc": "湍流强化对流传热（雷诺数-努塞尔类比）",
     "source": {"model": "reynolds_number", "output": "reynolds", "stat": "mean"},
     "target": {"model": "heat_conduction", "param": "conductivity"}, "scale": 0.0003, "ref": 100000.0, "offset": 0.0},
    {"id": "water_ecology", "name": "流体→生态", "desc": "水资源供给量决定生态承载力（水资源-生态容量）",
     "source": {"model": "fluid_pipe", "output": "flow_rate_m3_s", "stat": "mean"},
     "target": {"model": "ecosystem_logistic", "param": "carrying_capacity"}, "scale": 5.0, "ref": 0.1, "offset": 0.0},
    {"id": "flow_structure", "name": "流体→结构", "desc": "动压载荷转化为结构设计载荷（风压-结构校核）",
     "source": {"model": "bernoulli_flow", "output": "dynamic_pressure_Pa", "stat": "max"},
     "target": {"model": "beam_bending", "param": "load_max_kN"}, "scale": 0.004, "ref": 1000.0, "offset": 0.0},
    {"id": "headloss_pipe", "name": "流体→运筹", "desc": "沿程水头损失决定管道压降设计需求（管网水力设计）",
     "source": {"model": "darcy_friction", "output": "head_loss_m", "stat": "mean"},
     "target": {"model": "fluid_pipe", "param": "pressure_drop"}, "scale": 500.0, "ref": 20.0, "offset": 0.0},
    {"id": "oscillator_signal", "name": "电路→信号", "desc": "振荡电路幅值作为信号源强度（电子-信号链路）",
     "source": {"model": "rlc_oscillation", "output": "voltage_V", "stat": "max"},
     "target": {"model": "sine_waveform", "param": "amplitude"}, "scale": 0.04, "ref": 10.0, "offset": 0.0},
    {"id": "rc_control", "name": "电路→控制", "desc": "RC 电路响应决定被控对象增益（传感电路-控制系统）",
     "source": {"model": "circuit_rc", "output": "voltage_V", "stat": "mean"},
     "target": {"model": "pid_controller", "param": "plant_gain"}, "scale": 0.08, "ref": 5.0, "offset": 0.0},
    {"id": "filter_smoothing", "name": "电路→信号", "desc": "滤波器衰减特性决定平滑窗口需求（滤波-信号平滑）",
     "source": {"model": "lowpass_filter", "output": "gain_dB", "stat": "min"},
     "target": {"model": "moving_average_fir", "param": "window_size"}, "scale": 0.3, "ref": -20.0, "offset": 0.0},
]


def _extract_stat(points: list, key: str, stat: str) -> float:
    vals = [float(p.get(key, 0.0)) for p in points]
    if not vals:
        return 0.0
    if stat == "max":
        return max(vals)
    if stat == "min":
        return min(vals)
    if stat == "last":
        return vals[-1]
    return sum(vals) / len(vals)


def _clamp_param(model_id: str, key: str, value: float) -> float:
    for m in MODELS:
        if m["model_id"] == model_id:
            spec = m.get("inputs", {}).get(key)
            if spec:
                if "min" in spec:
                    value = max(float(spec["min"]), value)
                if "max" in spec:
                    value = min(float(spec["max"]), value)
            break
    return value


def _tu(lang: str, key: str) -> str:
    d = TEXTS.get(key, {})
    return d.get(lang, d.get("zh", key))


def _uses_for(lang: str, cat: str) -> list:
    if lang == "zh":
        return CATEGORY_USES.get(cat, DEFAULT_USES)
    d = USES_I18N.get(cat) or USES_I18N.get("_default", {})
    return d.get(lang) or d.get("en") or []


def _cpl(cid: str, lang: str, field: str) -> str:
    if lang == "zh":
        return ""
    d = COUPLINGS_I18N.get(cid, {})
    row = d.get(lang) or d.get("en")
    if row:
        return row.get(field, "")
    return ""


def run_coupled(workflow: list, params: dict, lang: str = "zh") -> dict:
    relevant = [c for c in COUPLINGS
                if c["source"]["model"] in workflow and c["target"]["model"] in workflow]
    base = {mid: dict(params.get(mid, {})) for mid in workflow}
    deltas = {c["id"]: 0.0 for c in relevant}
    iterations = 6
    for _it in range(iterations):
        results = {}
        for mid in workflow:
            results[mid] = STANDALONE[mid](base[mid])
        for c in relevant:
            src_points, _meta = results[c["source"]["model"]]
            stat = _extract_stat(src_points, c["source"]["output"], c.get("source", {}).get("stat", "mean"))
            target_delta = c["scale"] * (stat - c["ref"]) + c.get("offset", 0.0)
            deltas[c["id"]] = 0.7 * deltas[c["id"]] + 0.3 * target_delta
        for mid in workflow:
            base[mid] = dict(params.get(mid, {}))
        for c in relevant:
            key = c["target"]["param"]
            default_val = float(params.get(c["target"]["model"], {}).get(key, 0.0))
            base[c["target"]["model"]][key] = _clamp_param(c["target"]["model"], key, default_val + deltas[c["id"]])
    # ---- 通用自动关联：同物理量输出→参数 直接值传递（单位自动换算）----
    curated_targets = {(c["target"]["model"], c["target"]["param"]) for c in relevant}
    pre_results = {mid: STANDALONE[mid](base[mid]) for mid in workflow}
    auto_applied = []
    used_targets = set(curated_targets)
    for link in AUTO_LINKS:
        src_m, dst_m = link["source_model"], link["target_model"]
        if src_m not in workflow or dst_m not in workflow:
            continue
        if (dst_m, link["target_param"]) in used_targets:
            continue
        src_points, src_meta = pre_results[src_m]
        out_series = next((s for s in src_meta["series"] if s["key"] == link["source_output"]), None)
        if out_series is None:
            continue
        pspec = next((m["inputs"][link["target_param"]] for m in MODELS
                      if m["model_id"] == dst_m and link["target_param"] in m.get("inputs", {})), None)
        if pspec is None:
            continue
        stat = _extract_stat(src_points, link["source_output"], "mean")
        converted = _convert_unit(stat, str(out_series.get("unit", "")), str(pspec.get("unit", "")))
        base[dst_m][link["target_param"]] = _clamp_param(dst_m, link["target_param"], converted)
        used_targets.add((dst_m, link["target_param"]))
        auto_applied.append({
            "name": _tu(lang, "auto_name"),
            "desc": _tu(lang, "auto_desc") % (
                src_m, link["source_output"], dst_m, link["target_param"], link["family"], converted),
            "target_param": link["target_param"],
            "final_delta": round(converted, 4),
        })
    panels = []
    coupling_report = []
    for mid in workflow:
        pts, meta = STANDALONE[mid](base[mid])
        model_name = next((m["model_name"] for m in MODELS if m["model_id"] == mid), mid)
        panels.append({"model_id": mid, "label": model_name, "x_label": meta["x_label"],
                       "points": pts, "series": meta["series"]})
    for c in relevant:
        coupling_report.append({
            "name": _cpl(c["id"], lang, "name") or c["name"],
            "desc": _cpl(c["id"], lang, "desc") or c["desc"],
            "target_param": c["target"]["param"],
            "final_delta": round(deltas[c["id"]], 4),
        })
    for a in auto_applied:
        coupling_report.append(a)
    # 耦合总结
    parts = []
    for c in relevant:
        parts.append("「%s」：%s" % (_cpl(c["id"], lang, "name") or c["name"], _cpl(c["id"], lang, "desc") or c["desc"]) + (_tu(lang, "cpl_part") % (c["target"]["param"], deltas[c["id"]])))
    for a in auto_applied:
        parts.append("「%s」：%s" % (a["name"], a["desc"]))
    uses = []
    for mid in workflow:
        cat = MODEL_CATEGORY.get(mid, "")
        for u in _uses_for(lang, cat):
            if u not in uses:
                uses.append(u)
    total_links = len(relevant) + len(auto_applied)
    explanation = _tu(lang, "coupled_explain") % (len(workflow), total_links, "；".join(parts)) if parts else ""
    return {
        "status": "ok",
        "panels": panels,
        "couplings": coupling_report,
        "summary": {"point_count": sum(len(p["points"]) for p in panels), "panel_count": len(panels)},
        "conclusion": {"explanation": explanation, "uses": uses},
        "versions": {"service": "0.3.0", "coupled": True},
    }

CATEGORY_USES = {
    "aerospace": ["轨道任务规划", "推进系统设计", "轨道寿命预测"],
    "climate": ["气候变化预测", "政策情景评估", "灾害预警"],
    "ecosystem": ["种群保护规划", "生态系统管理", "疫情趋势预测"],
    "fluid": ["管道系统设计", "流动工况优化", "阻力与损失估算"],
    "aerodynamics": ["飞行器设计", "气动性能优化", "翼型选型"],
    "circuit": ["电路设计", "滤波器设计", "系统响应分析"],
    "thermo": ["热机效率优化", "传热系统设计", "能量损失分析"],
    "prob_stats": ["统计推断", "实验设计", "风险量化"],
    "network": ["网络结构设计", "传播控制", "鲁棒性评估"],
    "operations": ["资源优化配置", "排产与调度", "库存与订货决策"],
    "chemistry": ["反应条件优化", "工艺放大设计", "产量预测"],
    "electromagnetics": ["电磁器件设计", "输电系统规划", "电磁兼容分析"],
    "optics": ["光学系统设计", "成像质量评估", "光纤通信规划"],
    "acoustics": ["声学环境设计", "降噪设计", "声呐系统规划"],
    "structural": ["结构安全校核", "轻量化设计", "疲劳寿命评估"],
    "materials": ["材料选型", "工艺参数优化", "服役性能预测"],
    "control": ["控制器设计", "系统稳定性分析", "响应性能优化"],
    "signal": ["信号处理设计", "滤波参数选择", "通信系统设计"],
    "quantum": ["量子物理教学演示", "器件物理分析", "光谱识别"],
    "migration": ["人口流动预测", "城市规划", "移民政策评估"],
    "game_theory": ["策略决策分析", "机制设计", "行为预测"],
    "economics": ["经济政策评估", "市场分析", "投资决策"],
    "sociology": ["社会趋势预测", "政策效果评估", "群体行为分析"],
    "transportation": ["交通规划", "信号配时优化", "拥堵治理"],
    "finance": ["金融产品定价", "风险管理", "投资组合优化"],
    "geoscience": ["地质灾害评估", "资源勘探", "环境监测"],
    "astronomy": ["天体物理研究", "空间任务设计", "观测规划"],
    "psychology": ["行为预测", "界面与体验设计", "认知负荷评估"],
}
DEFAULT_USES = ["趋势预测", "参数敏感性分析", "方案对比"]


def _build_conclusion(model_id: str, x_label: str, series: list, points: list, lang: str = "zh") -> dict:
    shape = "稳定"
    first = last = peak = trough = 0.0
    if len(points) >= 3 and series:
        key = series[0]["key"]
        vals = [float(p.get(key, 0.0)) for p in points]
        first, last = vals[0], vals[-1]
        peak, trough = max(vals), min(vals)
        span = max(peak - trough, 1e-12)
        crossings = 0
        for i in range(2, len(vals)):
            if (vals[i - 1] - first) * (vals[i] - first) < 0:
                crossings += 1
        if crossings >= 4:
            shape = "周期性振荡"
        elif last > first + 0.08 * span:
            shape = "持续上升"
        elif last < first - 0.08 * span:
            shape = "持续下降"
        elif abs(last - first) < 0.02 * span:
            shape = "趋于稳定（收敛）"
    if lang != "zh":
        shape = {"周期性振荡": "shape_osc", "持续上升": "shape_rise",
                 "持续下降": "shape_fall", "趋于稳定（收敛）": "shape_converge",
                 "稳定": "shape_stable"}.get(shape, "shape_stable")
        shape = _tu(lang, shape)
    label = series[0]["label"] if series else "结果"
    if lang != "zh" and shape in ("稳定", "周期性振荡", "持续上升", "持续下降", "趋于稳定（收敛）"):
        shape = _tu(lang, {"稳定": "shape_stable", "周期性振荡": "shape_osc", "持续上升": "shape_rise",
                           "持续下降": "shape_fall", "趋于稳定（收敛）": "shape_converge"}[shape])
    explanation = _tu(lang, "explanation") % (label, x_label, shape, first, last, peak, trough)
    if series and len(series) > 1:
        explanation += ((" " if lang not in ("zh", "ja", "ko") else "") + (_tu(lang, "multi_series") % len(series)))
    uses = _uses_for(lang, MODEL_CATEGORY.get(model_id, ""))
    return {"explanation": explanation, "uses": uses}


def _apply_label_map(obj, lm):
    """递归将 obj 中字符串里的中文标签按 lm 替换（长词优先）。"""
    if not lm:
        return obj
    keys = sorted(lm.keys(), key=len, reverse=True)

    def rep(s):
        if isinstance(s, str):
            for k in keys:
                if k in s:
                    s = s.replace(k, lm[k])
        return s

    if isinstance(obj, dict):
        out = {}
        for k, v in obj.items():
            if k in ("explanation", "x_label", "label", "desc", "name", "unit") and isinstance(v, str):
                out[k] = rep(v)
            elif isinstance(v, (dict, list)):
                out[k] = _apply_label_map(v, lm)
            else:
                out[k] = v
        return out
    if isinstance(obj, list):
        return [_apply_label_map(v, lm) for v in obj]
    return obj
def run_workflow(body: dict) -> dict:
    workflow = body.get("workflow", [])
    params = body.get("parameters", {})
    lang = str(body.get("lang", "zh"))
    lm = body.get("label_map", {})
    if workflow == ["gmat_orbit", "nrlmsis", "drag"]:
        gp = params.get("gmat_orbit", {})
        np_ = params.get("nrlmsis", {})
        dp = params.get("drag", {})

        gmat_out = adapter_gmat_orbit(gp)
        epoch = _parse_iso(gmat_out["epoch"])
        points = adapter_nrlmsis(gmat_out["points"], epoch, np_)
        points = adapter_drag(points, dp)

        alts = [p["alt_km"] for p in points]
        rhos = [p["rho"] for p in points]
        drags = [p["drag_m_s2"] for p in points]

        result_points = []
        for p in points:
            dt = epoch + timedelta(seconds=p["t_sec"])
            result_points.append({
                "t": dt.strftime("%Y-%m-%dT%H:%M:%SZ"),
                "x": p["x_km"] * 1000.0, "y": p["y_km"] * 1000.0, "z": p["z_km"] * 1000.0,
                "vx": p["vx_kms"] * 1000.0, "vy": p["vy_kms"] * 1000.0, "vz": p["vz_kms"] * 1000.0,
                "alt_km": p["alt_km"], "rho": p["rho"], "drag_m_s2": p["drag_m_s2"],
            })
        return _apply_label_map({
            "status": "ok",
            "points": result_points,
            "x_label": "时间 (UTC)",
            "series": [
                {"key": "alt_km", "label": "高度 (公里)", "unit": "公里"},
                {"key": "rho", "label": "大气密度 (kg/m³)", "unit": "kg/m³"},
                {"key": "drag_m_s2", "label": "阻力加速度 (m/s²)", "unit": "m/s²"},
            ],
            "summary": {
                "point_count": len(result_points),
                "min_alt_km": round(min(alts), 3),
                "max_alt_km": round(max(alts), 3),
                "max_rho": max(rhos),
                "mean_rho": sum(rhos) / len(rhos),
                "max_drag_m_s2": max(drags),
            },
            "conclusion": _build_conclusion("gmat_orbit", "时间 (UTC)", [
                {"key": "alt_km", "label": "轨道高度", "unit": "公里"},
                {"key": "rho", "label": "大气密度", "unit": "kg/m³"},
                {"key": "drag_m_s2", "label": "阻力加速度", "unit": "m/s²"},
            ], result_points, lang),
            "versions": {"gmat": "R2026a", "nrlmsise00": "0.1.2", "service": "0.2.0"},
        }, lm)
    if len(workflow) == 1 and workflow[0] in STANDALONE:
        model_id = workflow[0]
        fn = STANDALONE[model_id]
        points, meta = fn(params.get(model_id, {}))
        return _apply_label_map({
            "status": "ok",
            "points": points,
            "x_label": meta["x_label"],
            "series": meta["series"],
            "summary": {"point_count": len(points)},
            "conclusion": _build_conclusion(model_id, meta["x_label"], meta["series"], points, lang),
            "versions": {"model": model_id, "service": "0.2.0"},
        }, lm)
    if len(workflow) >= 2 and all(m in STANDALONE for m in workflow):
        return _apply_label_map(run_coupled(workflow, params, lang), lm)
    raise ValueError(
        "不支持的工作流组合。当前支持：航天链路 [gmat_orbit, nrlmsis, drag]，"
        "单个独立模型，或多个独立模型（自动进行学科交叉耦合仿真）。")




def handle_couplings(body: dict) -> dict:
    """返回当前模型组合的耦合关系及其当前计算值。"""
    workflow = body.get("workflow", [])
    params = body.get("parameters", {})
    lang = str(body.get("lang", "zh"))
    lm = body.get("label_map", {})
    links = []
    for c in COUPLINGS:
        sm = c["source"]["model"]
        tm = c["target"]["model"]
        if sm in workflow and tm in workflow:
            stat = str(c.get("source", {}).get("stat", "mean"))
            src_value = None
            try:
                pts, _meta = STANDALONE[sm](dict(params.get(sm, {})))
                src_value = round(float(_extract_stat(pts, c["source"]["output"], stat)), 4)
            except Exception:
                src_value = None
            delta = None
            if src_value is not None:
                delta = round(c["scale"] * (src_value - c["ref"]) + c.get("offset", 0.0), 4)
            links.append({
                "id": c["id"],
                "name": _cpl(c["id"], lang, "name") or c["name"],
                "desc": _cpl(c["id"], lang, "desc") or c["desc"],
                "source_model": sm,
                "source_output": c["source"]["output"],
                "stat": stat,
                "source_value": src_value,
                "target_model": tm,
                "target_param": c["target"]["param"],
                "delta": delta,
                "scale": c["scale"],
                "ref": c["ref"],
            })
    return _apply_label_map({"status": "ok", "links": links}, lm)




class Handler(BaseHTTPRequestHandler):
    def log_message(self, fmt, *args):
        print("[service]", time.strftime("%H:%M:%S"), fmt % args, flush=True)

    def _json(self, code, obj):
        body = json.dumps(obj).encode("utf-8")
        self.send_response(code)
        self.send_header("Content-Type", "application/json; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path.startswith("/health"):
            self._json(200, {
                "status": "ok",
                "gmat": os.path.exists(GMAT_CONSOLE),
                "python": os.sys.version.split()[0],
            })
        elif self.path.startswith("/mock"):
            self._json(200, mock_workflow({}))
        elif self.path.startswith("/models"):
            self._json(200, {"status": "ok", "models": MODELS})
        else:
            self._json(404, {"status": "error", "message": "unknown route"})

    def do_POST(self):
        if self.path.startswith("/couplings"):
            try:
                length = int(self.headers.get("Content-Length", 0))
                raw = self.rfile.read(length)
                body = json.loads(raw.decode("utf-8"))
                self._json(200, handle_couplings(body))
            except Exception as exc:  # noqa: BLE001
                self._json(500, {"status": "error", "message": str(exc)})
        elif self.path.startswith("/run"):
            try:
                length = int(self.headers.get("Content-Length", 0))
                raw = self.rfile.read(length)
                body = json.loads(raw.decode("utf-8"))
                print("[service] run request:", json.dumps(body)[:200], flush=True)
                if body.get("mock"):
                    result = mock_workflow(body)
                else:
                    result = run_workflow(body)
                self._json(200, result)
            except Exception as exc:  # noqa: BLE001
                import traceback
                traceback.print_exc()
                self._json(500, {"status": "error", "message": str(exc)})
        else:
            self._json(404, {"status": "error", "message": "unknown route"})


def main():
    server = ThreadingHTTPServer(("127.0.0.1", 8765), Handler)
    print("[service] listening on http://127.0.0.1:8765", flush=True)
    server.serve_forever()


# ==== 多语言智能总结数据（10 语言） ====
USES_I18N = {
    "aerospace": {
        "en": ["Orbit mission planning", "Propulsion design", "Orbital lifetime prediction"],
        "fr": ["Planification de mission orbitale", "Conception de propulsion", "Prédiction de durée de vie orbitale"],
        "de": ["Bahnmissionsplanung", "Antriebsdesign", "Vorhersage der Bahnlebensdauer"],
        "es": ["Planificación de misiones orbitales", "Diseño de propulsión", "Predicción de vida orbital"],
        "ja": ["軌道ミッション計画", "推進系設計", "軌道寿命予測"],
        "pt": ["Planejamento de missão orbital", "Projeto de propulsão", "Previsão de vida orbital"],
        "it": ["Pianificazione missione orbitale", "Progettazione propulsione", "Previsione vita orbitale"],
        "ru": ["Планирование орбитальных миссий", "Проектирование двигателей", "Прогноз срока службы орбиты"],
        "ko": ["궤도 임무 계획", "추진계 설계", "궤도 수명 예측"],
    },
    "climate": {
        "en": ["Climate prediction", "Policy scenario assessment", "Disaster early warning"],
        "fr": ["Prévision climatique", "Évaluation de scénarios politiques", "Alerte précoce"],
        "de": ["Klimavorhersage", "Politikszenarien-Bewertung", "Katastrophenwarnung"],
        "es": ["Predicción climática", "Evaluación de escenarios", "Alerta temprana"],
        "ja": ["気候変動予測", "政策シナリオ評価", "災害早期警報"],
        "pt": ["Previsão climática", "Avaliação de cenários", "Alerta precoce"],
        "it": ["Previsione climatica", "Valutazione scenari", "Allerta precoce"],
        "ru": ["Прогноз климата", "Оценка сценариев политики", "Раннее предупреждение"],
        "ko": ["기후 예측", "정책 시나리오 평가", "재해 조기경보"],
    },
    "ecosystem": {
        "en": ["Population conservation", "Ecosystem management", "Epidemic forecasting"],
        "fr": ["Conservation des populations", "Gestion des écosystèmes", "Prévision épidémique"],
        "de": ["Populationsschutz", "Ökosystemmanagement", "Epidemievorhersage"],
        "es": ["Conservación de poblaciones", "Gestión de ecosistemas", "Predicción de epidemias"],
        "ja": ["個体群保護計画", "生態系管理", "感染症予測"],
        "pt": ["Conservação de populações", "Gestão de ecossistemas", "Previsão de epidemias"],
        "it": ["Conservazione popolazioni", "Gestione ecosistemi", "Previsione epidemie"],
        "ru": ["Охрана популяций", "Управление экосистемами", "Прогноз эпидемий"],
        "ko": ["개체군 보호 계획", "생태계 관리", "전염병 예측"],
    },
    "fluid": {
        "en": ["Piping design", "Flow optimization", "Drag & loss estimation"],
        "fr": ["Conception de conduites", "Optimisation d'écoulement", "Estimation des pertes"],
        "de": ["Rohrleitungsdesign", "Strömungsoptimierung", "Verlustabschätzung"],
        "es": ["Diseño de tuberías", "Optimización de flujo", "Estimación de pérdidas"],
        "ja": ["配管設計", "流動条件最適化", "抵抗損失推定"],
        "pt": ["Projeto de tubulação", "Otimização de escoamento", "Estimativa de perdas"],
        "it": ["Progettazione tubazioni", "Ottimizzazione flusso", "Stima perdite"],
        "ru": ["Проектирование трубопроводов", "Оптимизация течения", "Оценка потерь"],
        "ko": ["배관 설계", "유동 최적화", "저항 손실 산정"],
    },
    "aerodynamics": {
        "en": ["Aircraft design", "Aero performance optimization", "Airfoil selection"],
        "fr": ["Conception d'aéronefs", "Optimisation aérodynamique", "Choix de profil"],
        "de": ["Flugzeugdesign", "Aerodynamik-Optimierung", "Profilauswahl"],
        "es": ["Diseño de aeronaves", "Optimización aerodinámica", "Selección de perfil"],
        "ja": ["航空機設計", "空力性能最適化", "翼型選定"],
        "pt": ["Projeto de aeronaves", "Otimização aerodinâmica", "Seleção de aerofólio"],
        "it": ["Progettazione aeromobili", "Ottimizzazione aerodinamica", "Scelta profilo"],
        "ru": ["Проектирование ЛА", "Оптимизация аэродинамики", "Выбор профиля"],
        "ko": ["항공기 설계", "공력 성능 최적화", "익형 선정"],
    },
    "circuit": {
        "en": ["Circuit design", "Filter design", "System response analysis"],
        "fr": ["Conception de circuits", "Conception de filtres", "Analyse de réponse"],
        "de": ["Schaltungsdesign", "Filterdesign", "Systemantwortanalyse"],
        "es": ["Diseño de circuitos", "Diseño de filtros", "Análisis de respuesta"],
        "ja": ["回路設計", "フィルタ設計", "システム応答解析"],
        "pt": ["Projeto de circuitos", "Projeto de filtros", "Análise de resposta"],
        "it": ["Progettazione circuiti", "Progetto filtri", "Analisi risposta"],
        "ru": ["Проектирование схем", "Проектирование фильтров", "Анализ отклика"],
        "ko": ["회로 설계", "필터 설계", "시스템 응답 해석"],
    },
    "thermo": {
        "en": ["Engine efficiency", "Heat transfer design", "Energy loss analysis"],
        "fr": ["Optimisation du rendement", "Conception thermique", "Analyse des pertes"],
        "de": ["Wirkungsgrad-Optimierung", "Wärmeübertragungsdesign", "Energieverlustanalyse"],
        "es": ["Optimización de eficiencia", "Diseño térmico", "Análisis de pérdidas"],
        "ja": ["熱機関効率最適化", "伝熱系設計", "エネルギー損失解析"],
        "pt": ["Otimização de eficiência", "Projeto térmico", "Análise de perdas"],
        "it": ["Ottimizzazione rendimento", "Progettazione termica", "Analisi perdite"],
        "ru": ["Оптимизация КПД", "Проектирование теплопередачи", "Анализ потерь"],
        "ko": ["열기관 효율 최적화", "전열계 설계", "에너지 손실 분석"],
    },
    "prob_stats": {
        "en": ["Statistical inference", "Experiment design", "Risk quantification"],
        "fr": ["Inférence statistique", "Plan d'expérience", "Quantification du risque"],
        "de": ["Statistische Inferenz", "Versuchsplanung", "Risikoquantifizierung"],
        "es": ["Inferencia estadística", "Diseño de experimentos", "Cuantificación de riesgo"],
        "ja": ["統計的推論", "実験計画", "リスク定量化"],
        "pt": ["Inferência estatística", "Planejamento de experimentos", "Quantificação de risco"],
        "it": ["Inferenza statistica", "Disegno sperimentale", "Quantificazione rischio"],
        "ru": ["Статистический вывод", "Планирование экспериментов", "Оценка рисков"],
        "ko": ["통계적 추론", "실험 설계", "위험 정량화"],
    },
    "network": {
        "en": ["Network design", "Spread control", "Robustness assessment"],
        "fr": ["Conception de réseau", "Contrôle de propagation", "Évaluation de robustesse"],
        "de": ["Netzwerkdesign", "Ausbreitungskontrolle", "Robustheitsbewertung"],
        "es": ["Diseño de redes", "Control de propagación", "Evaluación de robustez"],
        "ja": ["ネットワーク設計", "伝播制御", "頑健性評価"],
        "pt": ["Projeto de rede", "Controle de propagação", "Avaliação de robustez"],
        "it": ["Progettazione rete", "Controllo diffusione", "Valutazione robustezza"],
        "ru": ["Проектирование сетей", "Контроль распространения", "Оценка устойчивости"],
        "ko": ["네트워크 설계", "전파 제어", "견고성 평가"],
    },
    "operations": {
        "en": ["Resource allocation", "Scheduling", "Inventory decisions"],
        "fr": ["Allocation de ressources", "Ordonnancement", "Décisions de stock"],
        "de": ["Ressourcenallokation", "Terminplanung", "Bestandsentscheidungen"],
        "es": ["Asignación de recursos", "Programación", "Decisiones de inventario"],
        "ja": ["資源最適配分", "生産スケジューリング", "在庫発注意思決定"],
        "pt": ["Alocação de recursos", "Programação", "Decisões de estoque"],
        "it": ["Allocazione risorse", "Pianificazione", "Decisioni inventario"],
        "ru": ["Распределение ресурсов", "Планирование", "Решения по запасам"],
        "ko": ["자원 최적 배분", "일정 계획", "재고·주문 의사결정"],
    },
    "chemistry": {
        "en": ["Reaction optimization", "Scale-up design", "Yield prediction"],
        "fr": ["Optimisation des réactions", "Conception scale-up", "Prédiction de rendement"],
        "de": ["Reaktionsoptimierung", "Scale-up-Design", "Ausbeutevorhersage"],
        "es": ["Optimización de reacción", "Diseño de escalado", "Predicción de rendimiento"],
        "ja": ["反応条件最適化", "スケールアップ設計", "収率予測"],
        "pt": ["Otimização de reação", "Projeto de escalonamento", "Previsão de rendimento"],
        "it": ["Ottimizzazione reazione", "Progetto scale-up", "Previsione resa"],
        "ru": ["Оптимизация реакций", "Масштабирование", "Прогноз выхода"],
        "ko": ["반응 조건 최적화", "스케일업 설계", "수율 예측"],
    },
    "electromagnetics": {
        "en": ["EM device design", "Power transmission planning", "EMC analysis"],
        "fr": ["Conception de dispositifs EM", "Planification de transmission", "Analyse CEM"],
        "de": ["EM-Bauteildesign", "Übertragungsplanung", "EMV-Analyse"],
        "es": ["Diseño de dispositivos EM", "Planificación de transmisión", "Análisis EMC"],
        "ja": ["電磁デバイス設計", "送電系統計画", "EMC解析"],
        "pt": ["Projeto de dispositivos EM", "Planejamento de transmissão", "Análise EMC"],
        "it": ["Progettazione dispositivi EM", "Pianificazione trasmissione", "Analisi EMC"],
        "ru": ["Проектирование ЭМ-устройств", "Планирование ЛЭП", "ЭМС-анализ"],
        "ko": ["전자기 소자 설계", "송전 계획", "전자파 적합성 분석"],
    },
    "optics": {
        "en": ["Optical system design", "Imaging quality", "Fiber comm planning"],
        "fr": ["Conception optique", "Qualité d'image", "Planification fibre"],
        "de": ["Optikdesign", "Bildqualitätsbewertung", "Glasfaserplanung"],
        "es": ["Diseño óptico", "Calidad de imagen", "Planificación de fibra"],
        "ja": ["光学系設計", "結像品質評価", "光ファイバー通信計画"],
        "pt": ["Projeto óptico", "Qualidade de imagem", "Planejamento de fibra"],
        "it": ["Progettazione ottica", "Qualità immagine", "Pianificazione fibra"],
        "ru": ["Проектирование оптики", "Оценка качества изображения", "Планирование ВОЛС"],
        "ko": ["광학계 설계", "결상 품질 평가", "광섬유 통신 계획"],
    },
    "acoustics": {
        "en": ["Acoustic environment design", "Noise reduction", "Sonar planning"],
        "fr": ["Conception acoustique", "Réduction de bruit", "Planification sonar"],
        "de": ["Akustikdesign", "Lärmminderung", "Sonarplanung"],
        "es": ["Diseño acústico", "Reducción de ruido", "Planificación sonar"],
        "ja": ["音響環境設計", "騒音低減設計", "ソナー計画"],
        "pt": ["Projeto acústico", "Redução de ruído", "Planejamento de sonar"],
        "it": ["Progettazione acustica", "Riduzione rumore", "Pianificazione sonar"],
        "ru": ["Акустическое проектирование", "Шумоподавление", "Планирование сонара"],
        "ko": ["음향 환경 설계", "소음 저감 설계", "소나 계획"],
    },
    "structural": {
        "en": ["Structural safety check", "Lightweight design", "Fatigue life assessment"],
        "fr": ["Vérification structurelle", "Allègement", "Évaluation de fatigue"],
        "de": ["Struktursicherheitsprüfung", "Leichtbau", "Ermüdungsbewertung"],
        "es": ["Verificación estructural", "Aligeramiento", "Evaluación de fatiga"],
        "ja": ["構造安全照査", "軽量化設計", "疲労寿命評価"],
        "pt": ["Verificação estrutural", "Projeto leve", "Avaliação de fadiga"],
        "it": ["Verifica strutturale", "Alleggerimento", "Valutazione fatica"],
        "ru": ["Проверка прочности", "Облегчение конструкции", "Оценка усталости"],
        "ko": ["구조 안전 검토", "경량화 설계", "피로 수명 평가"],
    },
    "materials": {
        "en": ["Material selection", "Process optimization", "Service performance prediction"],
        "fr": ["Choix de matériaux", "Optimisation des procédés", "Prédiction en service"],
        "de": ["Werkstoffauswahl", "Prozessoptimierung", "Einsatzvorhersage"],
        "es": ["Selección de materiales", "Optimización de proceso", "Predicción en servicio"],
        "ja": ["材料選定", "工程パラメータ最適化", "使用性能予測"],
        "pt": ["Seleção de materiais", "Otimização de processo", "Previsão em serviço"],
        "it": ["Scelta materiali", "Ottimizzazione processo", "Previsione in servizio"],
        "ru": ["Выбор материалов", "Оптимизация процессов", "Прогноз эксплуатации"],
        "ko": ["재료 선정", "공정 파라미터 최적화", "사용 성능 예측"],
    },
    "control": {
        "en": ["Controller design", "Stability analysis", "Response optimization"],
        "fr": ["Conception de contrôleurs", "Analyse de stabilité", "Optimisation de réponse"],
        "de": ["Reglerdesign", "Stabilitätsanalyse", "Antwortoptimierung"],
        "es": ["Diseño de controladores", "Análisis de estabilidad", "Optimización de respuesta"],
        "ja": ["コントローラ設計", "安定性解析", "応答性能最適化"],
        "pt": ["Projeto de controladores", "Análise de estabilidade", "Otimização de resposta"],
        "it": ["Progettazione controllori", "Analisi stabilità", "Ottimizzazione risposta"],
        "ru": ["Проектирование регуляторов", "Анализ устойчивости", "Оптимизация отклика"],
        "ko": ["제어기 설계", "안정성 해석", "응답 성능 최적화"],
    },
    "signal": {
        "en": ["Signal processing design", "Filter parameter selection", "Communication design"],
        "fr": ["Traitement du signal", "Choix des filtres", "Conception de communications"],
        "de": ["Signalverarbeitungsdesign", "Filterparameterwahl", "Kommunikationsdesign"],
        "es": ["Diseño de procesamiento", "Selección de filtros", "Diseño de comunicaciones"],
        "ja": ["信号処理設計", "フィルタパラメータ選定", "通信系設計"],
        "pt": ["Projeto de processamento", "Seleção de filtros", "Projeto de comunicações"],
        "it": ["Progettazione elaborazione", "Scelta filtri", "Progettazione comunicazioni"],
        "ru": ["Обработка сигналов", "Выбор фильтров", "Проектирование связи"],
        "ko": ["신호처리 설계", "필터 파라미터 선정", "통신계 설계"],
    },
    "quantum": {
        "en": ["Quantum teaching demo", "Device physics analysis", "Spectrum identification"],
        "fr": ["Démonstration pédagogique", "Analyse physique", "Identification spectrale"],
        "de": ["Quantenphysik-Demo", "Bauteilphysik", "Spektrenidentifikation"],
        "es": ["Demostración cuántica", "Análisis de dispositivos", "Identificación espectral"],
        "ja": ["量子物理教材デモ", "デバイス物理解析", "スペクトル同定"],
        "pt": ["Demonstração de ensino", "Análise de dispositivos", "Identificação espectral"],
        "it": ["Demo didattica", "Analisi dispositivi", "Identificazione spettri"],
        "ru": ["Учебные демонстрации", "Анализ приборов", "Идентификация спектров"],
        "ko": ["양자물리 교육 시연", "소자 물리 해석", "스펙트럼 식별"],
    },
    "migration": {
        "en": ["Migration prediction", "Urban planning", "Migration policy assessment"],
        "fr": ["Prévision des flux", "Urbanisme", "Évaluation des politiques"],
        "de": ["Migrationsvorhersage", "Stadtplanung", "Migrationspolitik"],
        "es": ["Predicción de flujos", "Urbanismo", "Evaluación de políticas"],
        "ja": ["人口移動予測", "都市計画", "移民政策評価"],
        "pt": ["Previsão de fluxos", "Planejamento urbano", "Avaliação de políticas"],
        "it": ["Previsione flussi", "Pianificazione urbana", "Valutazione politiche"],
        "ru": ["Прогноз миграции", "Градостроительство", "Оценка политики"],
        "ko": ["인구 이동 예측", "도시 계획", "이민 정책 평가"],
    },
    "game_theory": {
        "en": ["Strategic decision analysis", "Mechanism design", "Behavior prediction"],
        "fr": ["Analyse stratégique", "Conception de mécanismes", "Prédiction comportementale"],
        "de": ["Strategieanalyse", "Mechanismusdesign", "Verhaltensvorhersage"],
        "es": ["Análisis estratégico", "Diseño de mecanismos", "Predicción conductual"],
        "ja": ["戦略的意思決定分析", "メカニズムデザイン", "行動予測"],
        "pt": ["Análise estratégica", "Desenho de mecanismos", "Previsão comportamental"],
        "it": ["Analisi strategica", "Mechanism design", "Previsione comportamentale"],
        "ru": ["Анализ стратегий", "Дизайн механизмов", "Прогноз поведения"],
        "ko": ["전략 의사결정 분석", "메커니즘 설계", "행동 예측"],
    },
    "economics": {
        "en": ["Policy assessment", "Market analysis", "Investment decisions"],
        "fr": ["Évaluation de politiques", "Analyse de marché", "Décisions d'investissement"],
        "de": ["Politikbewertung", "Marktanalyse", "Investitionsentscheidungen"],
        "es": ["Evaluación de políticas", "Análisis de mercado", "Decisiones de inversión"],
        "ja": ["経済政策評価", "市場分析", "投資意思決定"],
        "pt": ["Avaliação de políticas", "Análise de mercado", "Decisões de investimento"],
        "it": ["Valutazione politiche", "Analisi di mercato", "Decisioni investimento"],
        "ru": ["Оценка политики", "Анализ рынка", "Инвестиционные решения"],
        "ko": ["경제정책 평가", "시장 분석", "투자 의사결정"],
    },
    "sociology": {
        "en": ["Social trend prediction", "Policy evaluation", "Group behavior analysis"],
        "fr": ["Prévision sociale", "Évaluation de politiques", "Analyse de groupes"],
        "de": ["Gesellschaftstrends", "Politikevaluation", "Gruppenanalyse"],
        "es": ["Predicción social", "Evaluación de políticas", "Análisis de grupos"],
        "ja": ["社会動向予測", "政策効果評価", "集団行動分析"],
        "pt": ["Previsão social", "Avaliação de políticas", "Análise de grupos"],
        "it": ["Previsione sociale", "Valutazione politiche", "Analisi gruppi"],
        "ru": ["Прогноз социальных трендов", "Оценка политики", "Анализ групп"],
        "ko": ["사회 동향 예측", "정책 효과 평가", "집단 행동 분석"],
    },
    "transportation": {
        "en": ["Transport planning", "Signal timing optimization", "Congestion management"],
        "fr": ["Planification des transports", "Optimisation des feux", "Gestion de la congestion"],
        "de": ["Verkehrsplanung", "Signaloptimierung", "Stau-Management"],
        "es": ["Planificación del transporte", "Optimización de semáforos", "Gestión de congestión"],
        "ja": ["交通計画", "信号現示最適化", "渋滞対策"],
        "pt": ["Planejamento de transporte", "Otimização de semáforos", "Gestão de congestionamento"],
        "it": ["Pianificazione trasporti", "Ottimizzazione semafori", "Gestione congestione"],
        "ru": ["Транспортное планирование", "Оптимизация сигналов", "Управление заторами"],
        "ko": ["교통 계획", "신호 시간 최적화", "혼잡 관리"],
    },
    "finance": {
        "en": ["Financial product pricing", "Risk management", "Portfolio optimization"],
        "fr": ["Valorisation de produits", "Gestion du risque", "Optimisation de portefeuille"],
        "de": ["Finanzproduktbewertung", "Risikomanagement", "Portfoliooptimierung"],
        "es": ["Valoración de productos", "Gestión de riesgo", "Optimización de cartera"],
        "ja": ["金融商品価格付け", "リスク管理", "ポートフォリオ最適化"],
        "pt": ["Precificação de produtos", "Gestão de risco", "Otimização de portfólio"],
        "it": ["Prezzatura prodotti", "Gestione rischio", "Ottimizzazione portafoglio"],
        "ru": ["Оценка финансовых продуктов", "Управление рисками", "Оптимизация портфеля"],
        "ko": ["금융상품 가격 결정", "리스크 관리", "포트폴리오 최적화"],
    },
    "geoscience": {
        "en": ["Geo-hazard assessment", "Resource exploration", "Environmental monitoring"],
        "fr": ["Évaluation des risques géologiques", "Exploration", "Surveillance environnementale"],
        "de": ["Gefahrenbewertung", "Ressourcenerkundung", "Umweltüberwachung"],
        "es": ["Evaluación de riesgos", "Exploración de recursos", "Monitoreo ambiental"],
        "ja": ["地質災害評価", "資源探査", "環境モニタリング"],
        "pt": ["Avaliação de riscos", "Exploração de recursos", "Monitoramento ambiental"],
        "it": ["Valutazione rischi", "Esplorazione risorse", "Monitoraggio ambientale"],
        "ru": ["Оценка георисков", "Разведка ресурсов", "Мониторинг среды"],
        "ko": ["지질재해 평가", "자원 탐사", "환경 모니터링"],
    },
    "astronomy": {
        "en": ["Astrophysics research", "Space mission design", "Observation planning"],
        "fr": ["Recherche astrophysique", "Conception de missions", "Planification d'observation"],
        "de": ["Astrophysik", "Missionsdesign", "Beobachtungsplanung"],
        "es": ["Investigación astrofísica", "Diseño de misiones", "Planificación de observación"],
        "ja": ["天体物理学研究", "宇宙ミッション設計", "観測計画"],
        "pt": ["Pesquisa astrofísica", "Projeto de missões", "Planejamento de observação"],
        "it": ["Ricerca astrofisica", "Progettazione missioni", "Pianificazione osservazioni"],
        "ru": ["Астрофизика", "Проектирование миссий", "Планирование наблюдений"],
        "ko": ["천체물리 연구", "우주 임무 설계", "관측 계획"],
    },
    "psychology": {
        "en": ["Behavior prediction", "UX design", "Cognitive load assessment"],
        "fr": ["Prédiction comportementale", "Design UX", "Évaluation de la charge cognitive"],
        "de": ["Verhaltensvorhersage", "UX-Design", "Kognitive Belastung"],
        "es": ["Predicción conductual", "Diseño UX", "Evaluación de carga cognitiva"],
        "ja": ["行動予測", "UI/UX設計", "認知負荷評価"],
        "pt": ["Previsão comportamental", "Design UX", "Avaliação de carga cognitiva"],
        "it": ["Previsione comportamento", "Design UX", "Valutazione carico cognitivo"],
        "ru": ["Прогноз поведения", "UX-дизайн", "Оценка когнитивной нагрузки"],
        "ko": ["행동 예측", "UX 설계", "인지 부하 평가"],
    },
    "_default": {
        "en": ["Trend prediction", "Sensitivity analysis", "Scenario comparison"],
        "fr": ["Prévision de tendance", "Analyse de sensibilité", "Comparaison de scénarios"],
        "de": ["Trendvorhersage", "Sensitivitätsanalyse", "Szenariovergleich"],
        "es": ["Predicción de tendencia", "Análisis de sensibilidad", "Comparación de escenarios"],
        "ja": ["トレンド予測", "感度解析", "シナリオ比較"],
        "pt": ["Previsão de tendência", "Análise de sensibilidade", "Comparação de cenários"],
        "it": ["Previsione di tendenza", "Analisi di sensibilità", "Confronto scenari"],
        "ru": ["Прогноз тренда", "Анализ чувствительности", "Сравнение сценариев"],
        "ko": ["추세 예측", "민감도 분석", "시나리오 비교"],
    },
}


TEXTS = {
    "shape_stable": {
        "en": "stable",
        "fr": "stable",
        "de": "stabil",
        "es": "estable",
        "ja": "安定",
        "pt": "estável",
        "it": "stabile",
        "ru": "стабильная",
        "ko": "안정",
    },
    "shape_osc": {
        "en": "periodically oscillating",
        "fr": "d'oscillation périodique",
        "de": "periodisch schwingend",
        "es": "de oscilación periódica",
        "ja": "周期的振動",
        "pt": "de oscilação periódica",
        "it": "di oscillazione periodica",
        "ru": "периодических колебаний",
        "ko": "주기적 진동",
    },
    "shape_rise": {
        "en": "sustained rise",
        "fr": "de hausse continue",
        "de": "anhaltenden Anstieg",
        "es": "de aumento sostenido",
        "ja": "持続的上昇",
        "pt": "de aumento sustentado",
        "it": "di aumento sostenuto",
        "ru": "устойчивого роста",
        "ko": "지속적 상승",
    },
    "shape_fall": {
        "en": "sustained decline",
        "fr": "de baisse continue",
        "de": "anhaltenden Rückgang",
        "es": "de descenso sostenido",
        "ja": "持続的下降",
        "pt": "de queda sustentada",
        "it": "di calo sostenuto",
        "ru": "устойчивого снижения",
        "ko": "지속적 하강",
    },
    "shape_converge": {
        "en": "converging",
        "fr": "de convergence",
        "de": "der Konvergenz",
        "es": "de convergencia",
        "ja": "安定（収束）",
        "pt": "de convergência",
        "it": "di convergenza",
        "ru": "сходимости",
        "ko": "안정(수렴)",
    },
    "explanation": {
        "zh": "曲线显示「%s」随「%s」呈%s趋势；起点 %.3g，终点 %.3g，全程最高 %.3g、最低 %.3g。",
        "en": "Curve «%s» vs «%s» shows a %s trend; start %.3g, end %.3g, max %.3g, min %.3g.",
        "fr": "La courbe « %s » selon « %s » suit une tendance %s ; début %.3g, fin %.3g, max %.3g, min %.3g.",
        "de": "Kurve «%s» über «%s» zeigt einen %s Trend; Start %.3g, Ende %.3g, Max %.3g, Min %.3g.",
        "es": "La curva «%s» frente a «%s» muestra una tendencia %s; inicio %.3g, fin %.3g, máx. %.3g, mín. %.3g.",
        "ja": "曲線「%s」対「%s」は%s傾向；始点 %.3g、終点 %.3g、最高 %.3g、最低 %.3g。",
        "pt": "A curva «%s» vs «%s» mostra tendência %s; início %.3g, fim %.3g, máx. %.3g, mín. %.3g.",
        "it": "La curva «%s» vs «%s» mostra una tendenza %s; inizio %.3g, fine %.3g, max %.3g, min %.3g.",
        "ru": "Кривая «%s» от «%s»: тренд %s; начало %.3g, конец %.3g, макс. %.3g, мин. %.3g.",
        "ko": "곡선「%s」-「%s」은 %s 추세입니다. 시작 %.3g, 끝 %.3g, 최고 %.3g, 최저 %.3g.",
    },
    "multi_series": {
        "zh": "该仿真共包含 %d 条相关曲线，可对比它们之间的联动关系。",
        "en": "This run contains %d related curves for comparing their coupling.",
        "fr": "Cette simulation contient %d courbes liées, à comparer entre elles.",
        "de": "Diese Simulation enthält %d gekoppelte Kurven zum Vergleich.",
        "es": "Esta simulación incluye %d curvas relacionadas para comparar.",
        "ja": "本シミュレーションには %d 本の関連曲線が含まれ、連動関係を比較できます。",
        "pt": "Esta simulação contém %d curvas relacionadas para comparar.",
        "it": "La simulazione contiene %d curve correlate da confrontare.",
        "ru": "Моделирование включает %d связанных кривых для сравнения.",
        "ko": "이 시뮬레이션은 %d개의 연관 곡선을 포함하며 연동 관계를 비교할 수 있습니다.",
    },
    "coupled_explain": {
        "zh": "本次为 %d 个模型的学科交叉联合仿真，共 %d 组协同关系生效：%s",
        "en": "Coupled run of %d models with %d active coupling relations: %s",
        "fr": "Simulation couplée de %d modèles, %d relations actives : %s",
        "de": "Gekoppelte Simulation von %d Modellen, %d aktive Kopplungen: %s",
        "es": "Simulación acoplada de %d modelos, %d relaciones activas: %s",
        "ja": "%d モデルの学際連成シミュレーション、%d 組の協調関係が有効：%s",
        "pt": "Simulação acoplada de %d modelos, %d relações ativas: %s",
        "it": "Simulazione accoppiata di %d modelli, %d relazioni attive: %s",
        "ru": "Совместное моделирование %d моделей, %d активных связей: %s",
        "ko": "%d개 모델 학제 연동 시뮬레이션, %d개 협조 관계 활성: %s",
    },
    "cpl_part": {
        "zh": "（参数 %s 最终调整 %.4g）",
        "en": " (parameter %s final adjustment %.4g)",
        "fr": " (paramètre %s ajusté de %.4g)",
        "de": " (Parameter %s endgültig angepasst um %.4g)",
        "es": " (parámetro %s ajuste final %.4g)",
        "ja": "（パラメータ %s 最終調整 %.4g）",
        "pt": " (parâmetro %s ajuste final %.4g)",
        "it": " (parametro %s regolazione finale %.4g)",
        "ru": " (параметр %s итоговая корректировка %.4g)",
        "ko": " (파라미터 %s 최종 조정 %.4g)",
    },
    "auto_name": {
        "zh": "自动关联",
        "en": "Auto Link",
        "fr": "Liaison auto",
        "de": "Auto-Kopplung",
        "es": "Enlace automático",
        "ja": "自動連携",
        "pt": "Ligação automática",
        "it": "Collegamento automatico",
        "ru": "Автосвязь",
        "ko": "자동 연계",
    },
    "auto_desc": {
        "zh": "%s 的输出「%s」传递给 %s 的参数「%s」（同物理量 %s，值 %.4g）",
        "en": "Output «%s» of %s feeds parameter «%s» of %s (same quantity %s, value %.4g)",
        "fr": "La sortie « %s » de %s alimente le paramètre « %s » de %s (même grandeur %s, valeur %.4g)",
        "de": "Ausgang «%s» von %s speist Parameter «%s» von %s (gleiche Größe %s, Wert %.4g)",
        "es": "La salida «%s» de %s alimenta el parámetro «%s» de %s (misma magnitud %s, valor %.4g)",
        "ja": "%s の出力「%s」が %s のパラメータ「%s」へ（同物理量 %s、値 %.4g）",
        "pt": "A saída «%s» de %s alimenta o parâmetro «%s» de %s (mesma grandeza %s, valor %.4g)",
        "it": "L'uscita «%s» di %s alimenta il parametro «%s» di %s (stessa grandezza %s, valore %.4g)",
        "ru": "Выход «%s» модели %s передаётся в параметр «%s» модели %s (величина %s, значение %.4g)",
        "ko": "%s의 출력「%s」이 %s의 파라미터「%s」로 전달 (동일 물리량 %s, 값 %.4g)",
    },
}



COUPLINGS_I18N = {
    "climate_ecosystem": {
        "en": {"name": "Climate→Ecosystem", "desc": "Global warming shifts population growth rates (global change biology)"},
        "fr": {"name": "Climat→Écosystème", "desc": "Le réchauffement modifie les taux de croissance des populations (biologie du changement global)"},
        "de": {"name": "Klima→Ökosystem", "desc": "Erderwärmung verändert Populationswachstumsraten (Global-Change-Biologie)"},
        "es": {"name": "Clima→Ecosistema", "desc": "El calentamiento altera las tasas de crecimiento poblacional (biología del cambio global)"},
        "ja": {"name": "気候→生態", "desc": "地球温暖化が個体群成長率を変化させる（地球変化生物学）"},
        "pt": {"name": "Clima→Ecossistema", "desc": "O aquecimento altera as taxas de crescimento populacional (biologia da mudança global)"},
        "it": {"name": "Clima→Ecosistema", "desc": "Il riscaldamento altera i tassi di crescita delle popolazioni (biologia del cambiamento globale)"},
        "ru": {"name": "Климат→Экосистема", "desc": "Потепление меняет темпы роста популяций (биология глобальных изменений)"},
        "ko": {"name": "기후→생태계", "desc": "지구온난화가 개체군 성장률을 변화(지구변화생물학)"},
    },
    "ecosystem_climate": {
        "en": {"name": "Ecosystem→Climate", "desc": "Vegetation biomass acts as carbon sink on greenhouse forcing (terrestrial carbon feedback)"},
        "fr": {"name": "Écosystème→Climat", "desc": "La biomasse végétale régule le forçage radiatif (rétroaction du carbone terrestre)"},
        "de": {"name": "Ökosystem→Klima", "desc": "Vegetationsbiomasse als Kohlenstoffsenke wirkt auf Treibhausantrieb (terrestrische Rückkopplung)"},
        "es": {"name": "Ecosistema→Clima", "desc": "La biomasa vegetal regula el forzamiento invernadero (retroalimentación del carbono terrestre)"},
        "ja": {"name": "生態→気候", "desc": "植生バイオマスが炭素吸収源として温室強制力を調節（陸域炭素フィードバック）"},
        "pt": {"name": "Ecossistema→Clima", "desc": "A biomassa vegetal regula o forçamento de efeito estufa (retroação do carbono terrestre)"},
        "it": {"name": "Ecosistema→Clima", "desc": "La biomassa vegetale regola il forzante serra (retroazione del carbonio terrestre)"},
        "ru": {"name": "Экосистема→Климат", "desc": "Биомасса растительности регулирует парниковое воздействие (углеродная обратная связь)"},
        "ko": {"name": "생태계→기후", "desc": "식생 바이오매스가 탄소흡수원으로 온실 강제력 조절(육상 탄소 피드백)"},
    },
    "climate_migration": {
        "en": {"name": "Climate→Migration", "desc": "Warming intensifies climate migration (IPCC climate migration assessment)"},
        "fr": {"name": "Climat→Migration", "desc": "Le réchauffement accentue les migrations climatiques (évaluation IPCC)"},
        "de": {"name": "Klima→Migration", "desc": "Erwärmung verstärkt Klimamigration (IPCC-Bewertung)"},
        "es": {"name": "Clima→Migración", "desc": "El calentamiento intensifica la migración climática (evaluación IPCC)"},
        "ja": {"name": "気候→人口移動", "desc": "温暖化が気候移民を深刻化（IPCC気候移民評価）"},
        "pt": {"name": "Clima→Migração", "desc": "O aquecimento intensifica a migração climática (avaliação IPCC)"},
        "it": {"name": "Clima→Migrazione", "desc": "Il riscaldamento intensifica la migrazione climatica (valutazione IPCC)"},
        "ru": {"name": "Климат→Миграция", "desc": "Потепление усиливает климатическую миграцию (оценка МГЭИК)"},
        "ko": {"name": "기후→인구이동", "desc": "온난화가 기후 이주 심화(IPCC 기후 이주 평가)"},
    },
    "ecology_migration": {
        "en": {"name": "Ecosystem→Migration", "desc": "Declining carrying capacity drives rural out-migration (environmental degradation migration)"},
        "fr": {"name": "Écosystème→Migration", "desc": "La baisse de capacité d'accueil pousse l'exode rural (migration de dégradation environnementale)"},
        "de": {"name": "Ökosystem→Migration", "desc": "Sinkende Tragfähigkeit treibt Landflucht (umweltbedingte Migration)"},
        "es": {"name": "Ecosistema→Migración", "desc": "La menor capacidad de carga impulsa la emigración rural (migración por degradación)"},
        "ja": {"name": "生態→人口移動", "desc": "環境収容力低下が農村人口流出を促す（環境劣化移民）"},
        "pt": {"name": "Ecossistema→Migração", "desc": "A queda da capacidade de suporte impulsiona o êxodo rural (migração por degradação)"},
        "it": {"name": "Ecosistema→Migrazione", "desc": "La ridotta capacità portante spinge l'esodo rurale (migrazione da degrado)"},
        "ru": {"name": "Экосистема→Миграция", "desc": "Снижение ёмкости среды стимулирует отток из сёл (миграция деградации)"},
        "ko": {"name": "생태계→인구이동", "desc": "환경수용력 저하가 농촌 인구 유출 촉진(환경 악화 이주)"},
    },
    "economy_transport": {
        "en": {"name": "Economy→Transport", "desc": "Economic output drives travel demand (income elasticity of travel demand)"},
        "fr": {"name": "Économie→Transport", "desc": "La production économique stimule la demande de déplacements (élasticité-revenu)"},
        "de": {"name": "Wirtschaft→Verkehr", "desc": "Wirtschaftsleistung treibt Verkehrsnachfrage (Einkommenselastizität)"},
        "es": {"name": "Economía→Transporte", "desc": "La producción económica impulsa la demanda de viajes (elasticidad ingreso)"},
        "ja": {"name": "経済→交通", "desc": "経済産出が交通需要を牽引（交通需要の所得弾力性）"},
        "pt": {"name": "Economia→Transporte", "desc": "A produção econômica impulsiona a demanda de viagens (elasticidade-renda)"},
        "it": {"name": "Economia→Trasporti", "desc": "La produzione economica guida la domanda di viaggi (elasticità al reddito)"},
        "ru": {"name": "Экономика→Транспорт", "desc": "Экономический выпуск стимулирует спрос на поездки (эластичность по доходу)"},
        "ko": {"name": "경제→교통", "desc": "경제 산출이 통행 수요 견인(통행 수요 소득탄력성)"},
    },
    "economy_migration": {
        "en": {"name": "Economy→Migration", "desc": "Economic gaps strengthen labor migration push (labor mobility theory)"},
        "fr": {"name": "Économie→Migration", "desc": "Les écarts économiques renforcent la migration du travail (théorie de la mobilité)"},
        "de": {"name": "Wirtschaft→Migration", "desc": "Wirtschaftsgefälle verstärkt Arbeitsmigration (Arbeitsmobilitätstheorie)"},
        "es": {"name": "Economía→Migración", "desc": "Las brechas económicas refuerzan la migración laboral (teoría de movilidad)"},
        "ja": {"name": "経済→人口移動", "desc": "経済格差が労働移動のプッシュ要因を強化（労働移動理論）"},
        "pt": {"name": "Economia→Migração", "desc": "As diferenças econômicas reforçam a migração de trabalho (teoria da mobilidade)"},
        "it": {"name": "Economia→Migrazione", "desc": "I divari economici rafforzano la migrazione del lavoro (teoria della mobilità)"},
        "ru": {"name": "Экономика→Миграция", "desc": "Экономические разрывы усиливают трудовую миграцию (теория мобильности)"},
        "ko": {"name": "경제→인구이동", "desc": "경제 격차가 노동 이주 추진력 강화(노동 이동 이론)"},
    },
    "transport_climate": {
        "en": {"name": "Transport→Climate", "desc": "More trips raise emissions and greenhouse forcing (transport carbon accounting)"},
        "fr": {"name": "Transport→Climat", "desc": "Plus de déplacements accroît émissions et forçage (bilan carbone des transports)"},
        "de": {"name": "Verkehr→Klima", "desc": "Mehr Verkehr erhöht Emissionen und Treibhausantrieb (Verkehrs-CO2-Bilanz)"},
        "es": {"name": "Transporte→Clima", "desc": "Más viajes aumentan emisiones y forzamiento (contabilidad de carbono)"},
        "ja": {"name": "交通→気候", "desc": "交通量増加が排出と温室強制力を増大（交通炭素排出算定）"},
        "pt": {"name": "Transporte→Clima", "desc": "Mais viagens aumentam emissões e forçamento (contabilidade de carbono)"},
        "it": {"name": "Trasporti→Clima", "desc": "Più viaggi aumentano emissioni e forzante (contabilità del carbonio)"},
        "ru": {"name": "Транспорт→Климат", "desc": "Рост поездок увеличивает выбросы и парниковое воздействие (учёт углерода)"},
        "ko": {"name": "교통→기후", "desc": "통행량 증가가 배출과 온실 강제력 증대(교통 탄소배출 산정)"},
    },
    "game_society": {
        "en": {"name": "Game→Society", "desc": "Cooperation evolution lowers collective action costs (evolutionary games & collective action)"},
        "fr": {"name": "Jeu→Société", "desc": "L'évolution de la coopération réduit les coûts de l'action collective (jeux évolutionnaires)"},
        "de": {"name": "Spiel→Gesellschaft", "desc": "Kooperationsentwicklung senkt Kosten kollektiven Handelns (evolutionäre Spiele)"},
        "es": {"name": "Juego→Sociedad", "desc": "La evolución de la cooperación reduce costes de acción colectiva (juegos evolutivos)"},
        "ja": {"name": "ゲーム→社会", "desc": "協力の進化が集団行動の参加コストを低下（進化ゲームと集団行動）"},
        "pt": {"name": "Jogo→Sociedade", "desc": "A evolução da cooperação reduz custos da ação coletiva (jogos evolutivos)"},
        "it": {"name": "Gioco→Società", "desc": "L'evoluzione della cooperazione riduce i costi dell'azione collettiva (giochi evolutivi)"},
        "ru": {"name": "Игра→Общество", "desc": "Эволюция кооперации снижает издержки коллективных действий (эволюционные игры)"},
        "ko": {"name": "게임→사회", "desc": "협력 진화가 집단행동 참여비용 절감(진화게임과 집단행동)"},
    },
    "network_rumor": {
        "en": {"name": "Network→Society", "desc": "Network connectivity accelerates rumor spread (network structure effects on diffusion)"},
        "fr": {"name": "Réseau→Société", "desc": "La connectivité accélère la propagation des rumeurs (effets de structure)"},
        "de": {"name": "Netzwerk→Gesellschaft", "desc": "Netzwerkkonnektivität beschleunigt Gerüchteverbreitung (Struktureffekte)"},
        "es": {"name": "Red→Sociedad", "desc": "La conectividad acelera la propagación de rumores (efectos estructurales)"},
        "ja": {"name": "ネットワーク→社会", "desc": "ネットワーク連結性が噂の拡散を加速（情報拡散の構造効果）"},
        "pt": {"name": "Rede→Sociedade", "desc": "A conectividade acelera a propagação de boatos (efeitos estruturais)"},
        "it": {"name": "Rete→Società", "desc": "La connettività accelera la diffusione di voci (effetti strutturali)"},
        "ru": {"name": "Сеть→Общество", "desc": "Связность сети ускоряет распространение слухов (структурные эффекты)"},
        "ko": {"name": "네트워크→사회", "desc": "네트워크 연결성이 루머 확산 가속(정보확산 구조효과)"},
    },
    "energy_climate": {
        "en": {"name": "Thermo→Climate", "desc": "Higher engine efficiency lowers emission intensity (efficiency-emission coupling)"},
        "fr": {"name": "Thermo→Climat", "desc": "Un meilleur rendement réduit l'intensité d'émission (couplage rendement-émissions)"},
        "de": {"name": "Thermo→Klima", "desc": "Höherer Wirkungsgrad senkt Emissionsintensität (Effizienz-Emissions-Kopplung)"},
        "es": {"name": "Termo→Clima", "desc": "Mayor eficiencia reduce la intensidad de emisiones (acoplamiento eficiencia-emisión)"},
        "ja": {"name": "熱力学→気候", "desc": "熱機関効率向上が排出原単位を低減（効率-排出結合）"},
        "pt": {"name": "Termo→Clima", "desc": "Maior eficiência reduz a intensidade de emissões (acoplamento eficiência-emissão)"},
        "it": {"name": "Termo→Clima", "desc": "Maggiore efficienza riduce l'intensità di emissione (accoppiamento efficienza-emissioni)"},
        "ru": {"name": "Термо→Климат", "desc": "Рост КПД снижает интенсивность выбросов (связь КПД-выбросы)"},
        "ko": {"name": "열역학→기후", "desc": "열기관 효율 향상이 배출 원단위 절감(효율-배출 결합)"},
    },
    "finance_economy": {
        "en": {"name": "Finance→Economy", "desc": "Widening credit spreads curb corporate investment (financial accelerator)"},
        "fr": {"name": "Finance→Économie", "desc": "L'élargissement des spreads freine l'investissement (accélérateur financier)"},
        "de": {"name": "Finanzen→Wirtschaft", "desc": "Steigende Kreditspreads bremsen Investitionen (Finanzakzelerator)"},
        "es": {"name": "Finanzas→Economía", "desc": "Mayores diferenciales frenan la inversión (acelerador financiero)"},
        "ja": {"name": "金融→経済", "desc": "信用スプレッド拡大が企業投資を抑制（金融アクセラレーター）"},
        "pt": {"name": "Finanças→Economia", "desc": "Spreads de crédito maiores freiam o investimento (acelerador financeiro)"},
        "it": {"name": "Finanza→Economia", "desc": "Spread creditizi in aumento frenano gli investimenti (acceleratore finanziario)"},
        "ru": {"name": "Финансы→Экономика", "desc": "Расширение кредитных спредов сдерживает инвестиции (финансовый акселератор)"},
        "ko": {"name": "금융→경제", "desc": "신용 스프레드 확대가 기업 투자 억제(금융 가속기)"},
    },
    "economy_finance": {
        "en": {"name": "Economy→Finance", "desc": "Economic overheating raises floating rates (Taylor rule logic)"},
        "fr": {"name": "Économie→Finance", "desc": "La surchauffe économique pousse les taux variables (logique de Taylor)"},
        "de": {"name": "Wirtschaft→Finanzen", "desc": "Überhitzung hebt variable Zinsen (Taylor-Regel-Logik)"},
        "es": {"name": "Economía→Finanzas", "desc": "El sobrecalentamiento eleva las tasas flotantes (lógica de Taylor)"},
        "ja": {"name": "経済→金融", "desc": "経済過熱が変動金利を押し上げ（テイラー・ルール思想）"},
        "pt": {"name": "Economia→Finanças", "desc": "O superaquecimento eleva as taxas flutuantes (lógica de Taylor)"},
        "it": {"name": "Economia→Finanza", "desc": "Il surriscaldamento alza i tassi variabili (logica di Taylor)"},
        "ru": {"name": "Экономика→Финансы", "desc": "Перегрев экономики повышает плавающие ставки (логика Тейлора)"},
        "ko": {"name": "경제→금융", "desc": "경제 과열이 변동금리 상승(테일러 준칙 논리)"},
    },
    "aero_structure": {
        "en": {"name": "Aero→Structure", "desc": "Wind load power becomes structural load (wind engineering design)"},
        "fr": {"name": "Aéro→Structure", "desc": "La puissance du vent devient charge structurelle (ingénierie du vent)"},
        "de": {"name": "Aero→Struktur", "desc": "Windlastleistung wird Strukturlast (Windtechnik)"},
        "es": {"name": "Aero→Estructura", "desc": "La potencia del viento se convierte en carga estructural (ingeniería del viento)"},
        "ja": {"name": "空力→構造", "desc": "風荷重パワーが構造荷重に変換（風工学的構造設計）"},
        "pt": {"name": "Aero→Estrutura", "desc": "A potência do vento vira carga estrutural (engenharia do vento)"},
        "it": {"name": "Aero→Struttura", "desc": "La potenza del vento diventa carico strutturale (ingegneria del vento)"},
        "ru": {"name": "Аэро→Конструкция", "desc": "Мощность ветровой нагрузки переходит в нагрузку конструкции (ветровая инженерия)"},
        "ko": {"name": "공기역학→구조", "desc": "풍하중 출력이 구조하중으로 전환(풍공학 구조설계)"},
    },
    "psychology_game": {
        "en": {"name": "Psychology→Game", "desc": "Loss aversion shifts bargaining acceptance thresholds (behavioral game theory)"},
        "fr": {"name": "Psycho→Jeu", "desc": "L'aversion à la perte modifie les seuils d'acceptation (théorie comportementale)"},
        "de": {"name": "Psychologie→Spiel", "desc": "Verlustaversion ändert Akzeptanzschwellen (Verhaltensspieltheorie)"},
        "es": {"name": "Psicología→Juego", "desc": "La aversión a la pérdida altera los umbrales de aceptación (teoría conductual)"},
        "ja": {"name": "心理→ゲーム", "desc": "損失回避度が交渉受容閾値を変化（行動ゲーム理論）"},
        "pt": {"name": "Psicologia→Jogo", "desc": "A aversão à perda altera os limiares de aceitação (teoria comportamental)"},
        "it": {"name": "Psicologia→Gioco", "desc": "L'avversione alla perdita sposta le soglie di accettazione (teoria comportamentale)"},
        "ru": {"name": "Психология→Игра", "desc": "Неприятие потерь меняет пороги принятия (поведенческая теория игр)"},
        "ko": {"name": "심리→게임", "desc": "손실회피가 협상 수용 임계값 변화(행동게임이론)"},
    },
    "psychology_transport": {
        "en": {"name": "Psychology→Transport", "desc": "Higher cognitive load amplifies speed-accident risk (driver distraction studies)"},
        "fr": {"name": "Psycho→Transport", "desc": "La charge cognitive accroît le risque d'accident (études sur la distraction)"},
        "de": {"name": "Psychologie→Verkehr", "desc": "Kognitive Last erhöht Unfallrisiko (Ablenkungsforschung)"},
        "es": {"name": "Psicología→Transporte", "desc": "Mayor carga cognitiva amplifica el riesgo (estudios de distracción)"},
        "ja": {"name": "心理→交通", "desc": "認知負荷上昇が速度事故リスクを拡大（運転注意散漫研究）"},
        "pt": {"name": "Psicologia→Transporte", "desc": "Maior carga cognitiva amplia o risco (estudos de distração)"},
        "it": {"name": "Psicologia→Trasporti", "desc": "Maggior carico cognitivo amplifica il rischio (studi sulla distrazione)"},
        "ru": {"name": "Психология→Транспорт", "desc": "Рост когнитивной нагрузки повышает риск ДТП (исследования отвлечения)"},
        "ko": {"name": "심리→교통", "desc": "인지부하 상승이 속도 사고위험 증폭(운전 산만 연구)"},
    },
    "signal_control": {
        "en": {"name": "Signal→Control", "desc": "Filter SNR determines usable controller gain (noise-limited control)"},
        "fr": {"name": "Signal→Contrôle", "desc": "Le SNR du filtrage détermine le gain utilisable (contrôle limité par le bruit)"},
        "de": {"name": "Signal→Regelung", "desc": "Filter-SNR bestimmt nutzbare Verstärkung (rauschbegrenzte Regelung)"},
        "es": {"name": "Señal→Control", "desc": "El SNR del filtro determina la ganancia útil (control limitado por ruido)"},
        "ja": {"name": "信号→制御", "desc": "フィルタSN比が制御器の使用可能ゲインを決定（ノイズ制限制御）"},
        "pt": {"name": "Sinal→Controle", "desc": "O SNR do filtro determina o ganho útil (controle limitado por ruído)"},
        "it": {"name": "Segnale→Controllo", "desc": "L'SNR del filtro determina il guadagno utile (controllo limitato dal rumore)"},
        "ru": {"name": "Сигнал→Управление", "desc": "С/Ш фильтра определяет допустимое усиление (управление при шуме)"},
        "ko": {"name": "신호→제어", "desc": "필터 SNR이 제어기 사용가능 이득 결정(잡음 제한 제어)"},
    },
    "erosion_refugee": {
        "en": {"name": "Geoscience→Society", "desc": "Worsening soil erosion drives displacement (environmental conflict studies)"},
        "fr": {"name": "Géoscience→Société", "desc": "L'érosion aggravée pousse au déplacement (études sur les conflits environnementaux)"},
        "de": {"name": "Geowissenschaft→Gesellschaft", "desc": "Verschärfte Bodenerosion treibt Vertreibung (Umweltkonfliktforschung)"},
        "es": {"name": "Geociencia→Sociedad", "desc": "La erosión agravada impulsa el desplazamiento (estudios de conflicto ambiental)"},
        "ja": {"name": "地学→社会", "desc": "土壌侵食悪化が避難を促進（環境紛争研究）"},
        "pt": {"name": "Geociência→Sociedade", "desc": "A erosão agravada impulsiona o deslocamento (estudos de conflito ambiental)"},
        "it": {"name": "Geoscienza→Società", "desc": "L'erosione aggravata spinge gli sfollamenti (studi sui conflitti ambientali)"},
        "ru": {"name": "Геонаука→Общество", "desc": "Усиление эрозии почв ведёт к перемещению (исследования экоконфликтов)"},
        "ko": {"name": "지구과학→사회", "desc": "토양침식 악화가 피난 촉진(환경분쟁 연구)"},
    },
    "material_structure": {
        "en": {"name": "Materials→Structure", "desc": "Grain refinement raises structural yield criteria (material-structure codesign)"},
        "fr": {"name": "Matériaux→Structure", "desc": "L'affinage du grain améliore le critère de limite élastique (conception intégrée)"},
        "de": {"name": "Werkstoffe→Struktur", "desc": "Kornfeinung hebt Streckgrenzenkriterium (integriertes Design)"},
        "es": {"name": "Materiales→Estructura", "desc": "El refinamiento del grano mejora el criterio de fluencia (diseño integrado)"},
        "ja": {"name": "材料→構造", "desc": "結晶粒微細化が構造降伏判定を向上（材料-構造一体設計）"},
        "pt": {"name": "Materiais→Estrutura", "desc": "O refino de grão melhora o critério de escoamento (projeto integrado)"},
        "it": {"name": "Materiali→Struttura", "desc": "L'affinamento del grano migliora il criterio di snervamento (progettazione integrata)"},
        "ru": {"name": "Материалы→Конструкция", "desc": "Измельчение зерна повышает критерий текучести (интегрированное проектирование)"},
        "ko": {"name": "재료→구조", "desc": "결정립 미세화가 구조 항복 판정 향상(재료-구조 일체 설계)"},
    },
    "queue_transit": {
        "en": {"name": "Operations→Transport", "desc": "Queue wait time determines transit headway policy (queueing service design)"},
        "fr": {"name": "RO→Transport", "desc": "Le temps d'attente détermine la fréquence des bus (théorie des files)"},
        "de": {"name": "OR→Verkehr", "desc": "Wartezeit bestimmt Bustaktstrategie (Warteschlangendesign)"},
        "es": {"name": "IO→Transporte", "desc": "El tiempo de espera determina la frecuencia de buses (diseño de colas)"},
        "ja": {"name": "オペレーションズ→交通", "desc": "待ち時間がバス発車戦略を決定（待ち行列サービス設計）"},
        "pt": {"name": "PO→Transporte", "desc": "O tempo de espera determina a estratégia de partidas (design de filas)"},
        "it": {"name": "RO→Trasporti", "desc": "Il tempo di attesa determina la strategia delle partenze (progettazione code)"},
        "ru": {"name": "ИО→Транспорт", "desc": "Время ожидания определяет стратегию рейсов (теория очередей)"},
        "ko": {"name": "경영과학→교통", "desc": "대기시간이 버스 배차 전략 결정(대기행렬 서비스 설계)"},
    },
    "climate_energy": {
        "en": {"name": "Climate→Thermo", "desc": "Warming raises cold-sink temperature and lowers cycle efficiency (thermal impact on power)"},
        "fr": {"name": "Climat→Thermo", "desc": "Le réchauffement élève la température froide et réduit le rendement (impact thermique)"},
        "de": {"name": "Klima→Thermo", "desc": "Erwärmung hebt Kältequellentemperatur und senkt Wirkungsgrad (thermischer Einfluss)"},
        "es": {"name": "Clima→Termo", "desc": "El calentamiento eleva la temperatura fría y reduce la eficiencia (impacto térmico)"},
        "ja": {"name": "気候→熱力学", "desc": "温暖化が低温源温度を上げサイクル効率を低下（発電への熱影響）"},
        "pt": {"name": "Clima→Termo", "desc": "O aquecimento eleva a temperatura fria e reduz a eficiência (impacto térmico)"},
        "it": {"name": "Clima→Termo", "desc": "Il riscaldamento alza la temperatura fredda e riduce il rendimento (impatto termico)"},
        "ru": {"name": "Климат→Термо", "desc": "Потепление повышает температуру холодного источника и снижает КПД (тепловое влияние)"},
        "ko": {"name": "기후→열역학", "desc": "온난화가 저온원 온도 상승·사이클 효율 저하(발전 열영향)"},
    },
    "hohmann_rocket": {
        "en": {"name": "Orbit→Propulsion", "desc": "Maneuver Δv determines propellant mass ratio (maneuver-propellant budget)"},
        "fr": {"name": "Orbite→Propulsion", "desc": "Le Δv de manœuvre détermine le rapport de masse d'ergols (budget propergol)"},
        "de": {"name": "Orbit→Antrieb", "desc": "Bahnänderungs-Δv bestimmt Treibstoffmassenverhältnis (Treibstoffbudget)"},
        "es": {"name": "Órbita→Propulsión", "desc": "El Δv determina la relación de masa de propelente (presupuesto de propelente)"},
        "ja": {"name": "軌道→推進", "desc": "軌道変更Δvが推進剤質量比を決定（軌道機動-推進剤予算）"},
        "pt": {"name": "Órbita→Propulsão", "desc": "O Δv determina a razão de massa de propelente (orçamento de propelente)"},
        "it": {"name": "Orbita→Propulsione", "desc": "Il Δv determina il rapporto di massa del propellente (budget propellente)"},
        "ru": {"name": "Орбита→Двигатели", "desc": "Δv манёвра определяет массовое отношение топлива (бюджет топлива)"},
        "ko": {"name": "궤도→추진", "desc": "기동 Δv가 추진제 질량비 결정(궤도기동-추진제 예산)"},
    },
    "entry_thermal": {
        "en": {"name": "Orbit→Thermo", "desc": "Reentry heat-flux peak sets TPS temperature difference (thermal protection design)"},
        "fr": {"name": "Orbite→Thermo", "desc": "Le pic de flux thermique fixe le ΔT du bouclier (conception de protection thermique)"},
        "de": {"name": "Orbit→Thermo", "desc": "Wiedereintritts-Wärmestrom bestimmt TPS-Temperaturdifferenz (Hitzeschutzdesign)"},
        "es": {"name": "Órbita→Termo", "desc": "El pico de flujo térmico fija el ΔT del escudo (diseño de protección térmica)"},
        "ja": {"name": "軌道→熱力学", "desc": "再突入熱流束ピークが熱防護構造の温度差を決定（熱防護系設計）"},
        "pt": {"name": "Órbita→Termo", "desc": "O pico de fluxo térmico define o ΔT do escudo (projeto de proteção térmica)"},
        "it": {"name": "Orbita→Termo", "desc": "Il picco di flusso termico fissa il ΔT dello scudo (progettazione TPS)"},
        "ru": {"name": "Орбита→Термо", "desc": "Пик теплового потока определяет ΔT теплозащиты (проектирование ТЗП)"},
        "ko": {"name": "궤도→열역학", "desc": "재진입 열유속 피크가 열방어 구조 온도차 결정(열방어계 설계)"},
    },
    "rocket_mach": {
        "en": {"name": "Orbit→Aero", "desc": "Rocket Δv corresponds to hypersonic flight regimes (propulsion-aero integration)"},
        "fr": {"name": "Orbite→Aéro", "desc": "Le Δv de fusée correspond à des régimes hypersoniques (intégration propulsion-aéro)"},
        "de": {"name": "Orbit→Aero", "desc": "Raketen-Δv entspricht Hyperschall-Regimen (Antrieb-Aero-Integration)"},
        "es": {"name": "Órbita→Aero", "desc": "El Δv del cohete corresponde a regímenes hipersónicos (integración propulsión-aero)"},
        "ja": {"name": "軌道→空力", "desc": "ロケットΔvが極超音速飛行条件に対応（推進-空力一体）"},
        "pt": {"name": "Órbita→Aero", "desc": "O Δv do foguete corresponde a regimes hipersônicos (integração propulsão-aero)"},
        "it": {"name": "Orbita→Aero", "desc": "Il Δv del razzo corrisponde a regimi ipersonici (integrazione propulsione-aero)"},
        "ru": {"name": "Орбита→Аэро", "desc": "Δv ракеты соответствует гиперзвуковым режимам (интеграция двигатель-аэродинамика)"},
        "ko": {"name": "궤도→공기역학", "desc": "로켓 Δv가 극초음속 비행 조건에 대응(추진-공력 통합)"},
    },
    "atmosphere_deorbit": {
        "en": {"name": "Aero→Orbit", "desc": "Atmosphere density profile sets effective drag for orbital decay (atmosphere-decay)"},
        "fr": {"name": "Aéro→Orbite", "desc": "Le profil de densité fixe la traînée effective de désorbitation (atmosphère-déclin)"},
        "de": {"name": "Aero→Orbit", "desc": "Dichteprofil bestimmt effektiven Widerstand für Bahnabstieg (Atmosphäre-Abstieg)"},
        "es": {"name": "Aero→Órbita", "desc": "El perfil de densidad fija la resistencia efectiva de decaimiento (atmósfera-decaimiento)"},
        "ja": {"name": "空力→軌道", "desc": "大気密度プロファイルが軌道減衰の実効抵抗係数を決定（大気-軌道減衰）"},
        "pt": {"name": "Aero→Órbita", "desc": "O perfil de densidade define o arrasto efetivo de decaimento (atmosfera-decaimento)"},
        "it": {"name": "Aero→Orbita", "desc": "Il profilo di densità fissa la resistenza effettiva di decadimento (atmosfera-decadimento)"},
        "ru": {"name": "Аэро→Орбита", "desc": "Профиль плотности определяет эффективное сопротивление схода (атмосфера-сход)"},
        "ko": {"name": "공기역학→궤도", "desc": "대기밀도 프로파일이 궤도감쇠 유효항력계수 결정(대기-궤도감쇠)"},
    },
    "mach_entry": {
        "en": {"name": "Aero→Orbit", "desc": "High Mach regimes correspond to reentry speeds (hypersonic reentry analysis)"},
        "fr": {"name": "Aéro→Orbite", "desc": "Les régimes à Mach élevé correspondent aux vitesses de rentrée (analyse hypersonique)"},
        "de": {"name": "Aero→Orbit", "desc": "Hohe Mach-Zahlen entsprechen Wiedereintrittsgeschwindigkeiten (Hyperschallanalyse)"},
        "es": {"name": "Aero→Órbita", "desc": "Regímenes de alto Mach corresponden a velocidades de reentrada (análisis hipersónico)"},
        "ja": {"name": "空力→軌道", "desc": "高マッハ条件が再突入速度に対応（極超音速再突入解析）"},
        "pt": {"name": "Aero→Órbita", "desc": "Regimes de alto Mach correspondem a velocidades de reentrada (análise hipersônica)"},
        "it": {"name": "Aero→Orbita", "desc": "Regimi ad alto Mach corrispondono a velocità di rientro (analisi ipersonica)"},
        "ru": {"name": "Аэро→Орбита", "desc": "Высокие числа Маха соответствуют скоростям входа (гиперзвуковой анализ)"},
        "ko": {"name": "공기역학→궤도", "desc": "고마하 조건이 재진입 속도에 대응(극초음속 재진입 해석)"},
    },
    "turbulence_heat": {
        "en": {"name": "Fluid→Thermo", "desc": "Turbulence enhances convective heat transfer (Reynolds-Nusselt analogy)"},
        "fr": {"name": "Fluide→Thermo", "desc": "La turbulence renforce la convection (analogie Reynolds-Nusselt)"},
        "de": {"name": "Fluid→Thermo", "desc": "Turbulenz verstärkt konvektive Wärmeübertragung (Reynolds-Nusselt-Analogie)"},
        "es": {"name": "Fluido→Termo", "desc": "La turbulencia mejora la convección (analogía Reynolds-Nusselt)"},
        "ja": {"name": "流体→熱力学", "desc": "乱流が対流熱伝達を強化（レイノルズ-ヌセルト相似）"},
        "pt": {"name": "Fluido→Termo", "desc": "A turbulência intensifica a convecção (analogia Reynolds-Nusselt)"},
        "it": {"name": "Fluido→Termo", "desc": "La turbolenza intensifica la convezione (analogia Reynolds-Nusselt)"},
        "ru": {"name": "Гидро→Термо", "desc": "Турбулентность усиливает конвективный теплообмен (аналогия Рейнольдса-Нуссельта)"},
        "ko": {"name": "유체→열역학", "desc": "난류가 대류열전달 강화(레이놀즈-누셀트 유사)"},
    },
    "water_ecology": {
        "en": {"name": "Fluid→Ecosystem", "desc": "Water supply determines ecological carrying capacity (water-ecology capacity)"},
        "fr": {"name": "Fluide→Écosystème", "desc": "L'offre en eau détermine la capacité écologique (capacité eau-écologie)"},
        "de": {"name": "Fluid→Ökosystem", "desc": "Wasserverfügbarkeit bestimmt ökologische Kapazität (Wasser-Öko-Kapazität)"},
        "es": {"name": "Fluido→Ecosistema", "desc": "El suministro de agua determina la capacidad ecológica (capacidad agua-ecología)"},
        "ja": {"name": "流体→生態", "desc": "水資源供給量が生態収容力を決定（水資源-生態容量）"},
        "pt": {"name": "Fluido→Ecossistema", "desc": "A oferta de água determina a capacidade ecológica (capacidade água-ecologia)"},
        "it": {"name": "Fluido→Ecosistema", "desc": "La disponibilità idrica determina la capacità ecologica (capacità acqua-ecologia)"},
        "ru": {"name": "Гидро→Экосистема", "desc": "Водоснабжение определяет экологическую ёмкость (вода-экология)"},
        "ko": {"name": "유체→생태계", "desc": "수자원 공급량이 생태 수용력 결정(수자원-생태용량)"},
    },
    "flow_structure": {
        "en": {"name": "Fluid→Structure", "desc": "Dynamic pressure becomes structural design load (wind-structure check)"},
        "fr": {"name": "Fluide→Structure", "desc": "La pression dynamique devient charge de conception (vérification vent-structure)"},
        "de": {"name": "Fluid→Struktur", "desc": "Staudruck wird zur Strukturauslegungslast (Wind-Struktur-Prüfung)"},
        "es": {"name": "Fluido→Estructura", "desc": "La presión dinámica se convierte en carga de diseño (verificación viento-estructura)"},
        "ja": {"name": "流体→構造", "desc": "動圧荷重が構造設計荷重に変換（風圧-構造照査）"},
        "pt": {"name": "Fluido→Estrutura", "desc": "A pressão dinâmica vira carga de projeto (verificação vento-estrutura)"},
        "it": {"name": "Fluido→Struttura", "desc": "La pressione dinamica diventa carico di progetto (verifica vento-struttura)"},
        "ru": {"name": "Гидро→Конструкция", "desc": "Скоростной напор переходит в расчётную нагрузку (ветер-конструкция)"},
        "ko": {"name": "유체→구조", "desc": "동압 하중이 구조 설계하중으로 전환(풍압-구조 검토)"},
    },
    "headloss_pipe": {
        "en": {"name": "Fluid→Operations", "desc": "Friction head loss determines pipe pressure-drop design (network hydraulics)"},
        "fr": {"name": "Fluide→RO", "desc": "La perte de charge fixe le dimensionnement des conduites (hydraulique de réseau)"},
        "de": {"name": "Fluid→OR", "desc": "Reibungsverlust bestimmt Rohrdruckabfall-Design (Netzhydraulik)"},
        "es": {"name": "Fluido→IO", "desc": "La pérdida de carga fija el diseño de caída de presión (hidráulica de redes)"},
        "ja": {"name": "流体→オペレーションズ", "desc": "沿程水頭損失が管路圧力降下設計を決定（管網水理設計）"},
        "pt": {"name": "Fluido→PO", "desc": "A perda de carga define o projeto de queda de pressão (hidráulica de rede)"},
        "it": {"name": "Fluido→RO", "desc": "La perdita di carico fissa il progetto della caduta di pressione (idraulica di rete)"},
        "ru": {"name": "Гидро→ИО", "desc": "Потери напора определяют проектирование перепада давления (гидравлика сетей)"},
        "ko": {"name": "유체→경영과학", "desc": "수두손실이 관로 압력강하 설계 결정(관망 수리설계)"},
    },
    "oscillator_signal": {
        "en": {"name": "Circuit→Signal", "desc": "Oscillator amplitude serves as signal source strength (electronics-signal chain)"},
        "fr": {"name": "Circuit→Signal", "desc": "L'amplitude d'oscillation sert d'intensité de source (chaîne électronique-signal)"},
        "de": {"name": "Schaltung→Signal", "desc": "Oszillatoramplitude als Signalquellenstärke (Elektronik-Signal-Kette)"},
        "es": {"name": "Circuito→Señal", "desc": "La amplitud del oscilador sirve de intensidad de fuente (cadena electrónica-señal)"},
        "ja": {"name": "回路→信号", "desc": "発振回路振幅が信号源強度となる（電子-信号リンク）"},
        "pt": {"name": "Circuito→Sinal", "desc": "A amplitude do oscilador serve de intensidade de fonte (cadeia eletrônica-sinal)"},
        "it": {"name": "Circuito→Segnale", "desc": "L'ampiezza dell'oscillatore serve da intensità sorgente (catena elettronica-segnale)"},
        "ru": {"name": "Цепь→Сигнал", "desc": "Амплитуда генератора служит мощностью источника (цепь электроника-сигнал)"},
        "ko": {"name": "회로→신호", "desc": "발진회로 진폭이 신호원 세기로 작용(전자-신호 링크)"},
    },
    "rc_control": {
        "en": {"name": "Circuit→Control", "desc": "RC circuit response determines plant gain (sensor-circuit control system)"},
        "fr": {"name": "Circuit→Contrôle", "desc": "La réponse du circuit RC détermine le gain du système (capteur-contrôle)"},
        "de": {"name": "Schaltung→Regelung", "desc": "RC-Antwort bestimmt Streckenverstärkung (Sensor-Regelkreis)"},
        "es": {"name": "Circuito→Control", "desc": "La respuesta RC determina la ganancia de la planta (sensor-control)"},
        "ja": {"name": "回路→制御", "desc": "RC回路応答が制御対象ゲインを決定（センサ回路-制御系）"},
        "pt": {"name": "Circuito→Controle", "desc": "A resposta RC determina o ganho da planta (sensor-controle)"},
        "it": {"name": "Circuito→Controllo", "desc": "La risposta RC determina il guadagno dell'impianto (sensore-controllo)"},
        "ru": {"name": "Цепь→Управление", "desc": "Отклик RC-цепи определяет усиление объекта (датчик-управление)"},
        "ko": {"name": "회로→제어", "desc": "RC 회로 응답이 플랜트 이득 결정(센서회로-제어계)"},
    },
    "filter_smoothing": {
        "en": {"name": "Circuit→Signal", "desc": "Filter attenuation determines smoothing window needs (filter-signal smoothing)"},
        "fr": {"name": "Circuit→Signal", "desc": "L'atténuation du filtre détermine la fenêtre de lissage (filtrage-lissage)"},
        "de": {"name": "Schaltung→Signal", "desc": "Filterdämpfung bestimmt Glättungsfenster (Filter-Signal-Glättung)"},
        "es": {"name": "Circuito→Señal", "desc": "La atenuación del filtro determina la ventana de suavizado (filtro-suavizado)"},
        "ja": {"name": "回路→信号", "desc": "フィルタ減衰特性が平滑化窓の要件を決定（フィルタ-信号平滑化）"},
        "pt": {"name": "Circuito→Sinal", "desc": "A atenuação do filtro determina a janela de suavização (filtro-suavização)"},
        "it": {"name": "Circuito→Segnale", "desc": "L'attenuazione del filtro determina la finestra di livellamento (filtro-livellamento)"},
        "ru": {"name": "Цепь→Сигнал", "desc": "Затухание фильтра определяет окно сглаживания (фильтр-сглаживание)"},
        "ko": {"name": "회로→신호", "desc": "필터 감쇠특성이 평활 윈도우 요건 결정(필터-신호 평활)"},
    },
}

if __name__ == "__main__":
    main()


