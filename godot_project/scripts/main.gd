extends Node3D

const SERVICE_URL := "http://127.0.0.1:8765"
const PYTHON_PATH := "C:/Users/zhang/AppData/Local/Programs/Python/Python312/python.exe"
const SERVICE_SCRIPT := "C:/Users/zhang/Documents/仿真平台/SimWorkbench/backend/service.py"
const SAVE_PATH := "user://disciplines.cfg"
const DEFAULT_PROJECT_DIR := "C:/Users/zhang/Desktop/SimProjects"
const AERO_BG_TEXTURE := preload("res://assets/bg_multi.jpg")
const CLIMATE_BG_TEXTURE := preload("res://assets/bg_multi.jpg")
const ECO_BG_TEXTURE := preload("res://assets/bg_multi.jpg")
const FLUID_BG_TEXTURE := preload("res://assets/bg_multi.jpg")
const AERODYN_BG_TEXTURE := preload("res://assets/bg_multi.jpg")
const CIRCUIT_BG_TEXTURE := preload("res://assets/bg_multi.jpg")
const MULTI_BG_TEXTURE := preload("res://assets/bg_multi.jpg")

const BG_TEXTURES := {
	"aero": AERO_BG_TEXTURE,
	"climate": CLIMATE_BG_TEXTURE,
	"ecosystem": ECO_BG_TEXTURE,
	"fluid": FLUID_BG_TEXTURE,
	"aero_dyn": AERODYN_BG_TEXTURE,
	"circuit": CIRCUIT_BG_TEXTURE,
}

const DISCIPLINES := [
	{"id": "aero", "label": "航天", "models": ["gmat_orbit", "nrlmsis", "drag", "hohmann_transfer", "rocket_equation", "entry_heating", "kepler_third_law", "escape_velocity", "sun_sync_inclination", "coverage_swath", "deorbit_time"]},
	{"id": "climate", "label": "气候", "models": ["climate_balance", "greenhouse_forcing", "cloud_albedo", "enso_recharge", "cyclone_mpi", "sea_level_rise", "hydrological_cycle", "ocean_acidification", "carbon_cycle_box", "ice_albedo_feedback", "urban_heat_island"]},
	{"id": "ecosystem", "label": "生态", "models": ["ecosystem_logistic", "lotka_volterra", "species_competition", "sir_epidemic", "trophic_pyramid", "island_biogeography", "metapopulation", "allee_effect", "food_chain_3", "shannon_index"]},
	{"id": "fluid", "label": "流体", "models": ["fluid_pipe", "reynolds_number", "bernoulli_flow", "boundary_layer", "darcy_friction", "cylinder_drag", "stokes_settling", "open_channel_flow", "couette_flow", "hydraulic_jump", "porous_media"]},
	{"id": "aero_dyn", "label": "空气动力", "models": ["aero_liftdrag", "isa_atmosphere", "induced_drag", "mach_number", "glide_ratio", "wind_turbine_power", "stall_speed", "propeller_thrust", "parachute_descent", "pitot_static"]},
	{"id": "circuit", "label": "电路", "models": ["circuit_rc", "rl_charge", "rlc_oscillation", "ac_impedance", "lowpass_filter", "voltage_divider", "diode_iv", "wheatstone_bridge", "opamp_gain", "transformer"]},
	{"id": "thermo", "label": "热力学", "models": ["ideal_gas_law", "carnot_efficiency", "otto_cycle", "rankine_efficiency", "heat_conduction", "newton_cooling", "stefan_boltzmann", "entropy_change", "clausius_clapeyron", "adiabatic_process", "van_der_waals", "thermal_expansion", "heat_exchanger_ntu", "exergy_efficiency", "thermal_resistance"]},
	{"id": "prob_stats", "label": "概率统计", "models": ["binomial_distribution", "poisson_distribution", "normal_distribution", "exponential_distribution", "central_limit_theorem", "law_of_large_numbers", "confidence_interval", "hypothesis_test", "monte_carlo_pi", "linear_regression", "correlation_coefficient", "chi_square_pdf", "t_distribution", "bayes_theorem", "random_walk"]},
	{"id": "network", "label": "网络科学", "models": ["erdos_renyi_giant", "watts_strogatz", "barabasi_scale_free", "hub_growth", "erdos_renyi_connectivity", "sir_on_network", "network_diameter", "clustering_coefficient", "small_world_path", "percolation_transition", "centrality_measures", "community_modularity", "network_robustness", "six_degrees", "erdos_renyi_degree"]},
	{"id": "operations", "label": "运筹学", "models": ["linear_programming", "transportation_problem", "assignment_problem", "queueing_mm1", "queueing_mmc", "inventory_eoq", "newsvendor", "shortest_path", "knapsack", "traveling_salesman", "critical_path", "decision_tree", "markov_chain", "forecasting_moving_avg", "game_saddle"]},
	{"id": "chemistry", "label": "化学", "models": ["reaction_rate_first", "reaction_rate_second", "arrhenius", "equilibrium_constant", "ph_calculation", "acid_base_titration", "buffer_capacity", "solubility_product", "partial_pressure", "lechatelier_equilibrium", "electrolysis_faraday", "nernst_equation", "michaelis_menten", "radioactive_decay", "combustion_enthalpy"]},
	{"id": "electromagnetics", "label": "电磁学", "models": ["coulomb_law", "electric_field_point", "electric_potential", "parallel_plate_capacitor", "capacitor_energy", "resistivity_ohm", "lorentz_force", "biot_savart", "solenoid_field", "faraday_induction", "skin_effect", "wave_impedance", "transmission_wavelength", "magnetic_dipole", "hall_effect"]},
	{"id": "optics", "label": "光学", "models": ["snell_law", "critical_angle", "lens_equation", "magnification", "thin_film_interference", "single_slit_diffraction", "diffraction_grating", "young_double_slit", "brewster_angle", "fresnel_reflectance", "optical_fiber_na", "doppler_shift_light", "planck_curve", "rayleigh_scattering", "fabry_perot"]},
	{"id": "acoustics", "label": "声学", "models": ["sound_speed", "doppler_effect", "sound_pressure_level", "standing_wave_tube", "organ_pipe", "string_frequency", "wave_intensity", "acoustic_impedance", "reverberation_time", "helmholtz_resonator", "beat_frequency", "decibel_addition", "threshold_of_hearing", "air_attenuation", "sonar_echo"]},
	{"id": "structural", "label": "结构力学", "models": ["hooke_law", "axial_deformation", "beam_bending", "cantilever_deflection", "buckling_euler", "shear_stress", "torsion_shaft", "bending_stress", "mohr_circle", "pressure_vessel", "spring_energy", "natural_frequency", "thermal_stress", "fatigue_sn_curve", "von_mises_yield"]},
	{"id": "materials", "label": "材料科学", "models": ["mixture_density", "composite_modulus", "hall_petch", "fick_diffusion", "gibbs_phase_rule", "lever_rule", "crystal_density", "thermal_diffusivity", "creep_rate", "ductile_brittle", "oxidation_growth", "intrinsic_carrier", "avrami_transformation", "grain_growth", "specific_strength"]},
	{"id": "control", "label": "控制理论", "models": ["step_response_first", "impulse_response_first", "step_response_second", "overshoot_vs_damping", "pid_controller", "root_locus", "bode_first", "bode_second", "nyquist_plot", "stability_margin", "lead_compensator", "state_space_sim", "lqr_control", "observer_estimation", "integral_windup"]},
	{"id": "signal", "label": "信号处理", "models": ["sine_waveform", "fourier_square_wave", "fft_spectrum", "amplitude_modulation", "frequency_modulation", "sampling_theorem", "butterworth_filter", "convolution_demo", "window_functions", "cross_correlation", "moving_average_fir", "short_time_energy", "noise_filtering", "dft_basics", "nyquist_alias", "quantization_noise"]},
	{"id": "quantum", "label": "量子基础", "models": ["photoelectric_effect", "de_broglie_wavelength", "uncertainty_principle", "particle_in_box", "hydrogen_spectrum", "wien_displacement", "quantum_tunneling", "harmonic_oscillator", "wave_packet", "harmonic_wavefunction", "hydrogen_wavefunction", "rabi_oscillation", "bell_correlation", "fermi_dirac", "bose_einstein", "compton_scattering", "zeeman_effect", "photon_number_density"]},
	{"id": "migration", "label": "人口迁移", "models": ["gravity_model", "push_pull_factors", "urbanization_curve", "rural_urban_migration", "migration_network", "distance_decay", "chain_migration", "brain_drain", "refugee_movement", "interprovincial_migration", "age_migration_profile", "step_migration", "diaspora_growth", "return_migration", "climate_migration", "assimilation_model"]},
	{"id": "game_theory", "label": "博弈论", "models": ["prisoners_dilemma", "mixed_strategy", "chicken_game", "stag_hunt", "battle_of_sexes", "ultimatum_game", "dictator_game", "public_goods_game", "iterated_pd", "replicator_dynamics", "hawk_dove", "coordination_network", "auction_first_price", "auction_second_price", "signaling_game"]},
	{"id": "economics", "label": "经济学", "models": ["supply_demand", "price_elasticity", "cobweb_model", "solow_growth", "keynesian_multiplier", "is_curve", "phillips_curve", "okun_law", "utility_maximization", "indifference_curve", "lorenz_curve", "compound_interest", "net_present_value", "cost_curves", "monopoly_markup", "pigou_tax", "ppp_exchange"]},
	{"id": "sociology", "label": "社会学", "models": ["opinion_dynamics", "threshold_contagion", "diffusion_of_innovation", "social_influence", "segregation_model", "network_closure", "status_hierarchy", "collective_action", "rumor_spreading", "cultural_drift", "trust_game", "social_mobility", "crime_deterrence", "digital_divide", "household_size", "social_capital"]},
	{"id": "transportation", "label": "交通科学", "models": ["greenshields_model", "car_following", "traffic_fundamental", "bottleneck_queue", "trip_generation", "modal_split", "braess_paradox", "user_equilibrium", "transit_frequency", "congestion_pricing", "parking_demand", "pedestrian_flow", "signal_timing", "accident_risk", "last_mile_logistics"]},
	{"id": "finance", "label": "金融数学", "models": ["black_scholes", "option_payoff", "binomial_tree", "portfolio_frontier", "capm", "bond_pricing", "duration_convexity", "annuity_pv", "value_at_risk", "sharpe_ratio", "geometric_brownian", "monte_carlo_option", "interest_rate_swap", "loan_amortization", "dividend_discount", "credit_spread"]},
	{"id": "geoscience", "label": "地球科学", "models": ["gutenberg_richter", "richter_energy", "seismic_wave_speed", "ocean_floor_subsidence", "geothermal_gradient", "groundwater_drawdown", "soil_erosion", "chemical_weathering", "atmospheric_lapse", "peak_discharge", "glacier_mass_balance", "isostatic_rebound", "sediment_transport", "aquifer_recharge", "magma_cooling", "isotope_fractionation"]},
	{"id": "astronomy", "label": "天文学", "models": ["orbital_velocity", "hill_sphere", "stellar_magnitude", "parallax_distance", "hr_main_sequence", "stellar_lifetime", "schwarzschild_radius", "hubble_law", "cosmological_redshift", "scale_factor", "roche_limit", "tidal_force", "synodic_period", "habitable_zone", "radial_velocity_method", "supernova_light_curve"]},
	{"id": "psychology", "label": "心理学决策", "models": ["prospect_theory", "probability_weighting", "loss_aversion", "delay_discounting", "weber_fechner", "stevens_power_law", "ebbinghaus_forgetting", "learning_curve", "signal_detection", "anchoring_effect", "cognitive_load", "risk_perception", "framing_effect", "stroop_effect", "working_memory", "emotional_contagion"]},
]

const EXTRA_LABELS := {
	"卡诺效率": {"en": "Carnot Efficiency", "fr": "Efficacité de Carnot", "de": "Carnot-Wirkungsgrad", "es": "Eficiencia de Carnot", "ja": "カルノー効率", "pt": "Eficiência de Carnot", "it": "Rendimento di Carnot", "ru": "КПД Карно", "ko": "카르노 효율"},

	"阻力加速度": {"en": "Drag Acceleration", "fr": "Accélération de traînée", "de": "Widerstandsbeschleunigung", "es": "Aceleración de arrastre", "ja": "抗力加速度", "pt": "Aceleração de arrasto", "it": "Accelerazione di resistenza", "ru": "Ускорение сопротивления", "ko": "항력 가속도"},	"公里": {"en": "km", "fr": "km", "de": "km", "es": "km", "ja": "km", "pt": "km", "it": "km", "ru": "км", "ko": "km"},
	"度": {"en": "deg", "fr": "deg", "de": "Grad", "es": "grados", "ja": "度", "pt": "graus", "it": "gradi", "ru": "град", "ko": "도"},
	"天": {"en": "d", "fr": "j", "de": "Tage", "es": "días", "ja": "日", "pt": "dias", "it": "giorni", "ru": "дн", "ko": "일"},
	"月": {"en": "mo", "fr": "mois", "de": "Monate", "es": "meses", "ja": "か月", "pt": "meses", "it": "mesi", "ru": "мес", "ko": "개월"},
	"年": {"en": "yr", "fr": "an", "de": "Jahre", "es": "años", "ja": "年", "pt": "anos", "it": "anni", "ru": "лет", "ko": "년"},
	"米": {"en": "m", "fr": "m", "de": "m", "es": "m", "ja": "m", "pt": "m", "it": "m", "ru": "м", "ko": "m"},
	"秒": {"en": "s", "fr": "s", "de": "s", "es": "s", "ja": "秒", "pt": "s", "it": "s", "ru": "с", "ko": "초"},
	"只": {"en": "ind.", "fr": "ind.", "de": "Ind.", "es": "ind.", "ja": "個体", "pt": "ind.", "it": "ind.", "ru": "особей", "ko": "마리"},
	"人": {"en": "people", "fr": "pers.", "de": "Pers.", "es": "pers.", "ja": "人", "pt": "pess.", "it": "pers.", "ru": "чел.", "ko": "명"},
	"级": {"en": "levels", "fr": "niveaux", "de": "Stufen", "es": "niveles", "ja": "段階", "pt": "níveis", "it": "livelli", "ru": "уровней", "ko": "단계"},
	"株": {"en": "plants", "fr": "plants", "de": "Pflanzen", "es": "plantas", "ja": "株", "pt": "plantas", "it": "piante", "ru": "растений", "ko": "그루"},
	"种": {"en": "species", "fr": "espèces", "de": "Arten", "es": "especies", "ja": "種", "pt": "espécies", "it": "specie", "ru": "видов", "ko": "종"},
	"千焦": {"en": "kJ", "fr": "kJ", "de": "kJ", "es": "kJ", "ja": "kJ", "pt": "kJ", "it": "kJ", "ru": "кДж", "ko": "kJ"},
	"欧姆": {"en": "Ω", "fr": "Ω", "de": "Ω", "es": "Ω", "ja": "Ω", "pt": "Ω", "it": "Ω", "ru": "Ом", "ko": "Ω"},
	"法拉": {"en": "F", "fr": "F", "de": "F", "es": "F", "ja": "F", "pt": "F", "it": "F", "ru": "Ф", "ko": "F"},
	"伏特": {"en": "V", "fr": "V", "de": "V", "es": "V", "ja": "V", "pt": "V", "it": "V", "ru": "В", "ko": "V"},
	"亨利": {"en": "H", "fr": "H", "de": "H", "es": "H", "ja": "H", "pt": "H", "it": "H", "ru": "Гн", "ko": "H"},
	"赫兹": {"en": "Hz", "fr": "Hz", "de": "Hz", "es": "Hz", "ja": "Hz", "pt": "Hz", "it": "Hz", "ru": "Гц", "ko": "Hz"},
	"安培": {"en": "A", "fr": "A", "de": "A", "es": "A", "ja": "A", "pt": "A", "it": "A", "ru": "А", "ko": "A"},
	"开尔文": {"en": "K", "fr": "K", "de": "K", "es": "K", "ja": "K", "pt": "K", "it": "K", "ru": "К", "ko": "K"},
	"摄氏度": {"en": "°C", "fr": "°C", "de": "°C", "es": "°C", "ja": "°C", "pt": "°C", "it": "°C", "ru": "°C", "ko": "°C"},
	"毫米": {"en": "mm", "fr": "mm", "de": "mm", "es": "mm", "ja": "mm", "pt": "mm", "it": "mm", "ru": "мм", "ko": "mm"},
	"帕斯卡": {"en": "Pa", "fr": "Pa", "de": "Pa", "es": "Pa", "ja": "Pa", "pt": "Pa", "it": "Pa", "ru": "Па", "ko": "Pa"},
	"瓦特": {"en": "W", "fr": "W", "de": "W", "es": "W", "ja": "W", "pt": "W", "it": "W", "ru": "Вт", "ko": "W"},
	"千克": {"en": "kg", "fr": "kg", "de": "kg", "es": "kg", "ja": "kg", "pt": "kg", "it": "kg", "ru": "кг", "ko": "kg"},
	"平方米": {"en": "m²", "fr": "m²", "de": "m²", "es": "m²", "ja": "m²", "pt": "m²", "it": "m²", "ru": "м²", "ko": "m²"},
	"平方公里": {"en": "km²", "fr": "km²", "de": "km²", "es": "km²", "ja": "km²", "pt": "km²", "it": "km²", "ru": "км²", "ko": "km²"},
	"平方米/千克": {"en": "m²/kg", "fr": "m²/kg", "de": "m²/kg", "es": "m²/kg", "ja": "m²/kg", "pt": "m²/kg", "it": "m²/kg", "ru": "м²/кг", "ko": "m²/kg"},
	"公里/秒": {"en": "km/s", "fr": "km/s", "de": "km/s", "es": "km/s", "ja": "km/s", "pt": "km/s", "it": "km/s", "ru": "км/с", "ko": "km/s"},
	"1/天": {"en": "1/d", "fr": "1/j", "de": "1/Tag", "es": "1/día", "ja": "1/日", "pt": "1/dia", "it": "1/giorno", "ru": "1/день", "ko": "1/일"},
	"1/月": {"en": "1/mo", "fr": "1/mois", "de": "1/Monat", "es": "1/mes", "ja": "1/か月", "pt": "1/mês", "it": "1/mese", "ru": "1/мес", "ko": "1/개월"},
	"1/年": {"en": "1/yr", "fr": "1/an", "de": "1/Jahr", "es": "1/año", "ja": "1/年", "pt": "1/ano", "it": "1/anno", "ru": "1/год", "ko": "1/년"},
	"1/度": {"en": "1/deg", "fr": "1/deg", "de": "1/Grad", "es": "1/grado", "ja": "1/度", "pt": "1/grau", "it": "1/grado", "ru": "1/град", "ko": "1/도"},
	"GtC/年": {"en": "GtC/yr", "fr": "GtC/an", "de": "GtC/Jahr", "es": "GtC/año", "ja": "GtC/年", "pt": "GtC/ano", "it": "GtC/anno", "ru": "ГтС/год", "ko": "GtC/년"},
	"气候敏感度": {"en": "Climate Sensitivity", "fr": "Sensibilité climatique", "de": "Klimasensitivität", "es": "Sensibilidad climática", "ja": "気候感度", "pt": "Sensibilidade climática", "it": "Sensibilità climatica", "ru": "Климатическая чувствительность", "ko": "기후 민감도"},
	"海温下限": {"en": "SST Min", "fr": "TSM min", "de": "SST min", "es": "TSM mín.", "ja": "海面水温下限", "pt": "TSM mín.", "it": "TSM min", "ru": "Мин. ТПО", "ko": "해수온 하한"},
	"海温上限": {"en": "SST Max", "fr": "TSM max", "de": "SST max", "es": "TSM máx.", "ja": "海面水温上限", "pt": "TSM máx.", "it": "TSM max", "ru": "Макс. ТПО", "ko": "해수온 상한"},
	"流出层温度": {"en": "Outflow Temperature", "fr": "Température de sortie", "de": "Ausstromtemperatur", "es": "Temperatura de salida", "ja": "流出層温度", "pt": "Temperatura de saída", "it": "Temperatura di uscita", "ru": "Температура оттока", "ko": "유출층 온도"},
	"最大温升": {"en": "Max Warming", "fr": "Réchauffement max", "de": "Max. Erwärmung", "es": "Calentamiento máx.", "ja": "最大昇温", "pt": "Aquecimento máx.", "it": "Riscaldamento max", "ru": "Макс. потепление", "ko": "최대 온난화"},
	"电感": {"en": "Inductance", "fr": "Inductance", "de": "Induktivität", "es": "Inductancia", "ja": "インダクタンス", "pt": "Indutância", "it": "Induttanza", "ru": "Индуктивность", "ko": "인덕턴스"},
	"输入电压": {"en": "Input Voltage", "fr": "Tension d'entrée", "de": "Eingangsspannung", "es": "Tensión de entrada", "ja": "入力電圧", "pt": "Tensão de entrada", "it": "Tensione di ingresso", "ru": "Входное напряжение", "ko": "입력 전압"},
	"饱和电流": {"en": "Saturation Current", "fr": "Courant de saturation", "de": "Sättigungsstrom", "es": "Corriente de saturación", "ja": "飽和電流", "pt": "Corrente de saturação", "it": "Corrente di saturazione", "ru": "Ток насыщения", "ko": "포화 전류"},
	"电压下限": {"en": "Voltage Min", "fr": "Tension min", "de": "Spannung min", "es": "Tensión mín.", "ja": "電圧下限", "pt": "Tensão mín.", "it": "Tensione min", "ru": "Мин. напряжение", "ko": "전압 하한"},
	"电压上限": {"en": "Voltage Max", "fr": "Tension max", "de": "Spannung max", "es": "Tensión máx.", "ja": "電圧上限", "pt": "Tensão máx.", "it": "Tensione max", "ru": "Макс. напряжение", "ko": "전압 상한"},
	"相变温度": {"en": "Transition Temperature", "fr": "Température de transition", "de": "Übergangstemperatur", "es": "Temperatura de transición", "ja": "転移温度", "pt": "Temperatura de transição", "it": "Temperatura di transizione", "ru": "Температура перехода", "ko": "전이 온도"},
	"相变宽度": {"en": "Transition Width", "fr": "Largeur de transition", "de": "Übergangsbreite", "es": "Ancho de transición", "ja": "転移幅", "pt": "Largura de transição", "it": "Larghezza di transizione", "ru": "Ширина перехода", "ko": "전이 폭"},
	"初级电压": {"en": "Primary Voltage", "fr": "Tension primaire", "de": "Primärspannung", "es": "Tensión primaria", "ja": "一次電圧", "pt": "Tensão primária", "it": "Tensione primaria", "ru": "Первичное напряжение", "ko": "1차 전압"},
	"体积下限": {"en": "Volume Min", "fr": "Volume min", "de": "Volumen min", "es": "Volumen mín.", "ja": "体積下限", "pt": "Volume mín.", "it": "Volume min", "ru": "Мин. объём", "ko": "부피 하한"},
	"体积上限": {"en": "Volume Max", "fr": "Volume max", "de": "Volumen max", "es": "Volumen máx.", "ja": "体積上限", "pt": "Volume máx.", "it": "Volume max", "ru": "Макс. объём", "ko": "부피 상한"},
	"热源温度": {"en": "Heat Source Temperature", "fr": "Température de source chaude", "de": "Wärmequellentemperatur", "es": "Temperatura de fuente caliente", "ja": "熱源温度", "pt": "Temperatura da fonte quente", "it": "Temperatura della sorgente calda", "ru": "Температура источника тепла", "ko": "열원 온도"},
	"冷源温度下限": {"en": "Cold Source Min", "fr": "Source froide min", "de": "Kältequelle min", "es": "Fuente fría mín.", "ja": "冷源温度下限", "pt": "Fonte fria mín.", "it": "Sorgente fredda min", "ru": "Мин. холодного источника", "ko": "저온원 하한"},
	"冷源温度上限": {"en": "Cold Source Max", "fr": "Source froide max", "de": "Kältequelle max", "es": "Fuente fría máx.", "ja": "冷源温度上限", "pt": "Fonte fria máx.", "it": "Sorgente fredda max", "ru": "Макс. холодного источника", "ko": "저온원 상한"},
	"冷凝温度": {"en": "Condenser Temperature", "fr": "Température du condenseur", "de": "Kondensatortemperatur", "es": "Temperatura del condensador", "ja": "凝縮温度", "pt": "Temperatura do condensador", "it": "Temperatura del condensatore", "ru": "Температура конденсатора", "ko": "응축 온도"},
	"锅炉温度下限": {"en": "Boiler Min", "fr": "Chaudière min", "de": "Kessel min", "es": "Caldera mín.", "ja": "ボイラー下限", "pt": "Caldeira mín.", "it": "Caldaia min", "ru": "Мин. котла", "ko": "보일러 하한"},
	"锅炉温度上限": {"en": "Boiler Max", "fr": "Chaudière max", "de": "Kessel max", "es": "Caldera máx.", "ja": "ボイラー上限", "pt": "Caldeira máx.", "it": "Caldaia max", "ru": "Макс. котла", "ko": "보일러 상한"},
	"最大温差": {"en": "Max Temp Difference", "fr": "Écart max de température", "de": "Max. Temperaturdifferenz", "es": "Diferencia máx. de temperatura", "ja": "最大温度差", "pt": "Diferença máx. de temperatura", "it": "Differenza max di temperatura", "ru": "Макс. разность температур", "ko": "최대 온도차"},
	"环境温度": {"en": "Ambient Temperature", "fr": "Température ambiante", "de": "Umgebungstemperatur", "es": "Temperatura ambiente", "ja": "環境温度", "pt": "Temperatura ambiente", "it": "Temperatura ambiente", "ru": "Температура окружающей среды", "ko": "주변 온도"},
	"初始温度": {"en": "Initial Temperature", "fr": "Température initiale", "de": "Anfangstemperatur", "es": "Temperatura inicial", "ja": "初期温度", "pt": "Temperatura inicial", "it": "Temperatura iniziale", "ru": "Начальная температура", "ko": "초기 온도"},
	"温度下限": {"en": "Temperature Min", "fr": "Température min", "de": "Temperatur min", "es": "Temperatura mín.", "ja": "温度下限", "pt": "Temperatura mín.", "it": "Temperatura min", "ru": "Мин. температура", "ko": "온도 하한"},
	"温度上限": {"en": "Temperature Max", "fr": "Température max", "de": "Temperatur max", "es": "Temperatura máx.", "ja": "温度上限", "pt": "Temperatura máx.", "it": "Temperatura max", "ru": "Макс. температура", "ko": "온도 상한"},
	"终温上限": {"en": "Final Temp Max", "fr": "Température finale max", "de": "Endtemperatur max", "es": "Temperatura final máx.", "ja": "終温度上限", "pt": "Temperatura final máx.", "it": "Temperatura finale max", "ru": "Макс. конечная температура", "ko": "최종 온도 상한"},
	"初始压强": {"en": "Initial Pressure", "fr": "Pression initiale", "de": "Anfangsdruck", "es": "Presión inicial", "ja": "初期圧力", "pt": "Pressão inicial", "it": "Pressione iniziale", "ru": "Начальное давление", "ko": "초기 압력"},
	"初始体积": {"en": "Initial Volume", "fr": "Volume initial", "de": "Anfangsvolumen", "es": "Volumen inicial", "ja": "初期体積", "pt": "Volume inicial", "it": "Volume iniziale", "ru": "Начальный объём", "ko": "초기 부피"},
	"末态体积下限": {"en": "Final Volume Min", "fr": "Volume final min", "de": "Endvolumen min", "es": "Volumen final mín.", "ja": "終状態体積下限", "pt": "Volume final mín.", "it": "Volume finale min", "ru": "Мин. конечный объём", "ko": "최종 부피 하한"},
	"末态体积上限": {"en": "Final Volume Max", "fr": "Volume final max", "de": "Endvolumen max", "es": "Volumen final máx.", "ja": "終状態体積上限", "pt": "Volume final máx.", "it": "Volume finale max", "ru": "Макс. конечный объём", "ko": "최종 부피 상한"},
	"热源温度下限": {"en": "Hot Source Min", "fr": "Source chaude min", "de": "Wärmequelle min", "es": "Fuente caliente mín.", "ja": "熱源温度下限", "pt": "Fonte quente mín.", "it": "Sorgente calda min", "ru": "Мин. горячего источника", "ko": "열원 하한"},
	"热源温度上限": {"en": "Hot Source Max", "fr": "Source chaude max", "de": "Wärmequelle max", "es": "Fuente caliente máx.", "ja": "熱源温度上限", "pt": "Fonte quente máx.", "it": "Sorgente calda max", "ru": "Макс. горячего источника", "ko": "열원 상한"},
	"参考温度": {"en": "Reference Temperature", "fr": "Température de référence", "de": "Referenztemperatur", "es": "Temperatura de referencia", "ja": "基準温度", "pt": "Temperatura de referência", "it": "Temperatura di riferimento", "ru": "Опорная температура", "ko": "기준 온도"},
	"总压": {"en": "Total Pressure", "fr": "Pression totale", "de": "Gesamtdruck", "es": "Presión total", "ja": "全圧", "pt": "Pressão total", "it": "Pressione totale", "ru": "Полное давление", "ko": "전압"},
	"标准电势": {"en": "Standard Potential", "fr": "Potentiel standard", "de": "Standardpotenzial", "es": "Potencial estándar", "ja": "標準電位", "pt": "Potencial padrão", "it": "Potenziale standard", "ru": "Стандартный потенциал", "ko": "표준 전위"},
	"电荷 1": {"en": "Charge 1", "fr": "Charge 1", "de": "Ladung 1", "es": "Carga 1", "ja": "電荷1", "pt": "Carga 1", "it": "Carica 1", "ru": "Заряд 1", "ko": "전하 1"},
	"电荷 2": {"en": "Charge 2", "fr": "Charge 2", "de": "Ladung 2", "es": "Carga 2", "ja": "電荷2", "pt": "Carga 2", "it": "Carica 2", "ru": "Заряд 2", "ko": "전하 2"},
	"电荷量": {"en": "Charge", "fr": "Charge", "de": "Ladung", "es": "Carga", "ja": "電荷量", "pt": "Carga", "it": "Carica", "ru": "Заряд", "ko": "전하량"},
	"最大电流": {"en": "Max Current", "fr": "Courant max", "de": "Max. Strom", "es": "Corriente máx.", "ja": "最大電流", "pt": "Corrente máx.", "it": "Corrente max", "ru": "Макс. ток", "ko": "최대 전류"},
	"最大磁场": {"en": "Max Magnetic Field", "fr": "Champ magnétique max", "de": "Max. Magnetfeld", "es": "Campo magnético máx.", "ja": "最大磁場", "pt": "Campo magnético máx.", "it": "Campo magnetico max", "ru": "Макс. магнитное поле", "ko": "최대 자기장"},
	"声源功率": {"en": "Source Power", "fr": "Puissance de source", "de": "Quellleistung", "es": "Potencia de fuente", "ja": "音源パワー", "pt": "Potência da fonte", "it": "Potenza della sorgente", "ru": "Мощность источника", "ko": "음원 파워"},
	"杨氏模量": {"en": "Young Modulus", "fr": "Module de Young", "de": "Elastizitätsmodul", "es": "Módulo de Young", "ja": "ヤング率", "pt": "Módulo de Young", "it": "Modulo di Young", "ru": "Модуль Юнга", "ko": "영률"},
	"最大载荷": {"en": "Max Load", "fr": "Charge max", "de": "Max. Last", "es": "Carga máx.", "ja": "最大荷重", "pt": "Carga máx.", "it": "Carico max", "ru": "Макс. нагрузка", "ko": "최대 하중"},
	"均布载荷": {"en": "Distributed Load", "fr": "Charge répartie", "de": "Streckenlast", "es": "Carga distribuida", "ja": "分布荷重", "pt": "Carga distribuída", "it": "Carico distribuito", "ru": "Распределённая нагрузка", "ko": "등분포 하중"},
	"最大剪力": {"en": "Max Shear Force", "fr": "Effort tranchant max", "de": "Max. Querkraft", "es": "Esfuerzo cortante máx.", "ja": "最大せん断力", "pt": "Esforço cortante máx.", "it": "Taglio max", "ru": "Макс. поперечная сила", "ko": "최대 전단력"},
	"剪切模量": {"en": "Shear Modulus", "fr": "Module de cisaillement", "de": "Schubmodul", "es": "Módulo de cizalladura", "ja": "せん断弾性率", "pt": "Módulo de cisalhamento", "it": "Modulo di taglio", "ru": "Модуль сдвига", "ko": "전단 탄성계수"},
	"最大扭矩": {"en": "Max Torque", "fr": "Couple max", "de": "Max. Drehmoment", "es": "Par máx.", "ja": "最大トルク", "pt": "Torque máx.", "it": "Coppia max", "ru": "Макс. крутящий момент", "ko": "최대 토크"},
	"最大弯矩": {"en": "Max Bending Moment", "fr": "Moment fléchissant max", "de": "Max. Biegemoment", "es": "Momento flector máx.", "ja": "最大曲げモーメント", "pt": "Momento fletor máx.", "it": "Momento flettente max", "ru": "Макс. изгибающий момент", "ko": "최대 휨모멘트"},
	"σx": {"en": "σx", "fr": "σx", "de": "σx", "es": "σx", "ja": "σx", "pt": "σx", "it": "σx", "ru": "σx", "ko": "σx"},
	"σy": {"en": "σy", "fr": "σy", "de": "σy", "es": "σy", "ja": "σy", "pt": "σy", "it": "σy", "ru": "σy", "ko": "σy"},
	"τxy": {"en": "τxy", "fr": "τxy", "de": "τxy", "es": "τxy", "ja": "τxy", "pt": "τxy", "it": "τxy", "ru": "τxy", "ko": "τxy"},
	"最大内压": {"en": "Max Internal Pressure", "fr": "Pression interne max", "de": "Max. Innendruck", "es": "Presión interna máx.", "ja": "最大内圧", "pt": "Pressão interna máx.", "it": "Pressione interna max", "ru": "Макс. внутреннее давление", "ko": "최대 내압"},
	"应力下限": {"en": "Stress Min", "fr": "Contrainte min", "de": "Spannung min", "es": "Tensión mín.", "ja": "応力下限", "pt": "Tensão mín.", "it": "Sforzo min", "ru": "Мин. напряжение", "ko": "응력 하한"},
	"应力上限": {"en": "Stress Max", "fr": "Contrainte max", "de": "Spannung max", "es": "Tensión máx.", "ja": "応力上限", "pt": "Tensão máx.", "it": "Sforzo max", "ru": "Макс. напряжение", "ko": "응력 상한"},
	"主应力 σ1": {"en": "Principal Stress σ1", "fr": "Contrainte principale σ1", "de": "Hauptspannung σ1", "es": "Tensión principal σ1", "ja": "主応力σ1", "pt": "Tensão principal σ1", "it": "Tensione principale σ1", "ru": "Главное напряжение σ1", "ko": "주응력 σ1"},
	"σ2 下限": {"en": "σ2 Min", "fr": "σ2 min", "de": "σ2 min", "es": "σ2 mín.", "ja": "σ2下限", "pt": "σ2 mín.", "it": "σ2 min", "ru": "Мин. σ2", "ko": "σ2 하한"},
	"σ2 上限": {"en": "σ2 Max", "fr": "σ2 max", "de": "σ2 max", "es": "σ2 máx.", "ja": "σ2上限", "pt": "σ2 máx.", "it": "σ2 max", "ru": "Макс. σ2", "ko": "σ2 상한"},
	"基体模量": {"en": "Matrix Modulus", "fr": "Module de matrice", "de": "Matrixmodul", "es": "Módulo de matriz", "ja": "マトリックス弾性率", "pt": "Módulo da matriz", "it": "Modulo della matrice", "ru": "Модуль матрицы", "ko": "기지 탄성계수"},
	"纤维模量": {"en": "Fiber Modulus", "fr": "Module de fibre", "de": "Fasermodul", "es": "Módulo de fibra", "ja": "繊維弾性率", "pt": "Módulo da fibra", "it": "Modulo della fibra", "ru": "Модуль волокна", "ko": "섬유 탄성계수"},
	"晶内阻力": {"en": "Lattice Resistance", "fr": "Résistance de réseau", "de": "Gitterwiderstand", "es": "Resistencia de red", "ja": "格子抵抗", "pt": "Resistência de rede", "it": "Resistenza del reticolo", "ru": "Сопротивление решётки", "ko": "격자 저항"},
	"上平台能量": {"en": "Upper Shelf Energy", "fr": "Énergie du plateau supérieur", "de": "Hochlagenenergie", "es": "Energía de meseta superior", "ja": "上部棚エネルギー", "pt": "Energia do patamar superior", "it": "Energia del ripiano superiore", "ru": "Энергия верхней полки", "ko": "상부 선반 에너지"},
	"下平台能量": {"en": "Lower Shelf Energy", "fr": "Énergie du plateau inférieur", "de": "Tieflagenenergie", "es": "Energía de meseta inferior", "ja": "下部棚エネルギー", "pt": "Energia do patamar inferior", "it": "Energia del ripiano inferiore", "ru": "Энергия нижней полки", "ko": "하부 선반 에너지"},
	"转变温度": {"en": "Transition Temperature", "fr": "Température de transition", "de": "Übergangstemperatur", "es": "Temperatura de transición", "ja": "転移温度", "pt": "Temperatura de transição", "it": "Temperatura di transizione", "ru": "Температура перехода", "ko": "전이 온도"},
	"转变宽度": {"en": "Transition Width", "fr": "Largeur de transition", "de": "Übergangsbreite", "es": "Ancho de transición", "ja": "転移幅", "pt": "Largura de transição", "it": "Larghezza di transizione", "ru": "Ширина перехода", "ko": "전이 폭"},
	"带隙": {"en": "Bandgap", "fr": "Bande interdite", "de": "Bandlücke", "es": "Banda prohibida", "ja": "バンドギャップ", "pt": "Bandgap", "it": "Bandgap", "ru": "Ширина запрещённой зоны", "ko": "밴드갭"},
	"逸出功": {"en": "Work Function", "fr": "Travail de sortie", "de": "Austrittsarbeit", "es": "Función de trabajo", "ja": "仕事関数", "pt": "Função trabalho", "it": "Lavoro di estrazione", "ru": "Работа выхода", "ko": "일함수"},
	"粒子能量": {"en": "Particle Energy", "fr": "Énergie de particule", "de": "Teilchenenergie", "es": "Energía de partícula", "ja": "粒子エネルギー", "pt": "Energia da partícula", "it": "Energia della particella", "ru": "Энергия частицы", "ko": "입자 에너지"},
	"势垒高度": {"en": "Barrier Height", "fr": "Hauteur de barrière", "de": "Barrierenhöhe", "es": "Altura de barrera", "ja": "障壁高さ", "pt": "Altura da barreira", "it": "Altezza della barriera", "ru": "Высота барьера", "ko": "장벽 높이"},
	"化学势": {"en": "Chemical Potential", "fr": "Potentiel chimique", "de": "Chemisches Potenzial", "es": "Potencial químico", "ja": "化学ポテンシャル", "pt": "Potencial químico", "it": "Potenziale chimico", "ru": "Химический потенциал", "ko": "화학 퍼텐셜"},
	"能量下限": {"en": "Energy Min", "fr": "Énergie min", "de": "Energie min", "es": "Energía mín.", "ja": "エネルギー下限", "pt": "Energia mín.", "it": "Energia min", "ru": "Мин. энергия", "ko": "에너지 하한"},
	"能量上限": {"en": "Energy Max", "fr": "Énergie max", "de": "Energie max", "es": "Energía máx.", "ja": "エネルギー上限", "pt": "Energia máx.", "it": "Energia max", "ru": "Макс. энергия", "ko": "에너지 상한"},
	"体积模量": {"en": "Bulk Modulus", "fr": "Module de compressibilité", "de": "Kompressionsmodul", "es": "Módulo volumétrico", "ja": "体積弾性率", "pt": "Módulo volumétrico", "it": "Modulo di compressibilità", "ru": "Объёмный модуль", "ko": "체적 탄성계수"},
	"地表温度": {"en": "Surface Temperature", "fr": "Température de surface", "de": "Oberflächentemperatur", "es": "Temperatura superficial", "ja": "地表温度", "pt": "Temperatura superficial", "it": "Temperatura superficiale", "ru": "Температура поверхности", "ko": "지표 온도"},
	"地温梯度": {"en": "Geothermal Gradient", "fr": "Gradient géothermique", "de": "Geothermischer Gradient", "es": "Gradiente geotérmico", "ja": "地温勾配", "pt": "Gradiente geotérmico", "it": "Gradiente geotermico", "ru": "Геотермический градиент", "ko": "지온 구배"},
	"海平面温度": {"en": "Sea Level Temperature", "fr": "Température au niveau de la mer", "de": "Meereshöhentemperatur", "es": "Temperatura a nivel del mar", "ja": "海面気温", "pt": "Temperatura ao nível do mar", "it": "Temperatura a livello del mare", "ru": "Температура на уровне моря", "ko": "해수면 온도"},
	"张力": {"en": "Tension", "fr": "Tension", "de": "Spannung", "es": "Tensión", "ja": "張力", "pt": "Tensão", "it": "Tensione", "ru": "Натяжение", "ko": "장력"},
	"主序寿命": {"en": "Main-Sequence Lifetime", "fr": "Durée de vie sur la séquence principale", "de": "Hauptreihen-Lebensdauer", "es": "Vida en secuencia principal", "ja": "主系列寿命", "pt": "Vida na sequência principal", "it": "Vita in sequenza principale", "ru": "Время жизни на главной последовательности", "ko": "주계열 수명"},
	"振动": {"en": "Vibration", "fr": "Vibration", "de": "Schwingung", "es": "Vibración", "ja": "振動", "pt": "Vibração", "it": "Vibrazione", "ru": "Вибрация", "ko": "진동"},
	"外行星": {"en": "Outer Planet", "fr": "Planète extérieure", "de": "Äußerer Planet", "es": "Planeta exterior", "ja": "外惑星", "pt": "Planeta exterior", "it": "Pianeta esterno", "ru": "Внешняя планета", "ko": "외행성"},
	"外行星周期": {"en": "Outer Planet Period", "fr": "Période de planète extérieure", "de": "Periode des äußeren Planeten", "es": "Período del planeta exterior", "ja": "外惑星周期", "pt": "Período do planeta exterior", "it": "Periodo del pianeta esterno", "ru": "Период внешней планеты", "ko": "외행성 주기"},
	"保温层": {"en": "Insulation Layer", "fr": "Couche isolante", "de": "Dämmschicht", "es": "Capa aislante", "ja": "断熱層", "pt": "Camada isolante", "it": "Strato isolante", "ru": "Изоляционный слой", "ko": "단열층"},
	"听阈": {"en": "Hearing Threshold", "fr": "Seuil d'audition", "de": "Hörschwelle", "es": "Umbral auditivo", "ja": "聴覚閾値", "pt": "Limiar auditivo", "it": "Soglia uditiva", "ru": "Порог слышимости", "ko": "청각 역치"},
	"听阈声压级": {"en": "Threshold SPL", "fr": "Niveau de pression au seuil", "de": "Schalldruckpegel an der Hörschwelle", "es": "SPL en el umbral", "ja": "聴覚閾値音圧レベル", "pt": "NPS no limiar", "it": "SPL alla soglia", "ru": "УЗД на пороге слышимости", "ko": "청각역치 음압레벨"},
	"运输": {"en": "Transport", "fr": "Transport", "de": "Transport", "es": "Transporte", "ja": "輸送", "pt": "Transporte", "it": "Trasporto", "ru": "Перевозка", "ko": "운송"},
	"营养": {"en": "Trophic", "fr": "Trophique", "de": "Trophisch", "es": "Trófico", "ja": "栄養", "pt": "Trófico", "it": "Trofico", "ru": "Трофический", "ko": "영양"},
	"营养级": {"en": "Trophic Level", "fr": "Niveau trophique", "de": "Trophieebene", "es": "Nivel trófico", "ja": "栄養段階", "pt": "Nível trófico", "it": "Livello trofico", "ru": "Трофический уровень", "ko": "영양 단계"},
	"不确定度": {"en": "Uncertainty", "fr": "Incertitude", "de": "Unsicherheit", "es": "Incertidumbre", "ja": "不確かさ", "pt": "Incerteza", "it": "Incertezza", "ru": "Неопределённость", "ko": "불확정도"},
	"热岛": {"en": "Heat Island", "fr": "Îlot de chaleur", "de": "Wärmeinsel", "es": "Isla de calor", "ja": "ヒートアイランド", "pt": "Ilha de calor", "it": "Isola di calore", "ru": "Остров тепла", "ko": "열섬"},
	"待测": {"en": "Under Test", "fr": "Sous test", "de": "Unter Test", "es": "Bajo prueba", "ja": "被測定", "pt": "Sob teste", "it": "Sotto test", "ru": "Измеряемый", "ko": "피측정"},
	"电桥": {"en": "Bridge", "fr": "Pont", "de": "Brücke", "es": "Puente", "ja": "ブリッジ", "pt": "Ponte", "it": "Ponte", "ru": "Мост", "ko": "브리지"},
	"峰值": {"en": "Peak", "fr": "Pic", "de": "Spitzen-", "es": "Pico", "ja": "ピーク", "pt": "Pico", "it": "Picco", "ru": "Пиковый", "ko": "피크"},
	"列表": {"en": "List", "fr": "Liste", "de": "Liste", "es": "Lista", "ja": "リスト", "pt": "Lista", "it": "Elenco", "ru": "Список", "ko": "목록"},
	"劈裂": {"en": "Splitting", "fr": "Éclatement", "de": "Aufspaltung", "es": "Desdoblamiento", "ja": "分裂", "pt": "Desdobramento", "it": "Sdoppiamento", "ru": "Расщепление", "ko": "갈라짐"},
	"国际": {"en": "International", "fr": "International", "de": "International", "es": "Internacional", "ja": "国際", "pt": "Internacional", "it": "Internazionale", "ru": "Международный", "ko": "국제"},
	"标准大气": {"en": "Standard Atmosphere", "fr": "Atmosphère standard", "de": "Standardatmosphäre", "es": "Atmósfera estándar", "ja": "標準大気", "pt": "Atmosfera padrão", "it": "Atmosfera standard", "ru": "Стандартная атмосфера", "ko": "표준 대기"},
	"频响": {"en": "Frequency Response", "fr": "Réponse en fréquence", "de": "Frequenzgang", "es": "Respuesta en frecuencia", "ja": "周波数応答", "pt": "Resposta em frequência", "it": "Risposta in frequenza", "ru": "АЧХ", "ko": "주파수 응답"},
	"低通滤波器": {"en": "Low-Pass Filter", "fr": "Filtre passe-bas", "de": "Tiefpassfilter", "es": "Filtro paso bajo", "ja": "ローパスフィルタ", "pt": "Filtro passa-baixa", "it": "Filtro passa-basso", "ru": "ФНЧ", "ko": "저역통과 필터"},
	"最终": {"en": "Final", "fr": "Final", "de": "Endgültig", "es": "Final", "ja": "最終", "pt": "Final", "it": "Finale", "ru": "Конечный", "ko": "최종"},
	"最终感染比例": {"en": "Final Infection Share", "fr": "Part infectée finale", "de": "Endgültiger Infektionsanteil", "es": "Proporción final infectada", "ja": "最終感染割合", "pt": "Participação final infectada", "it": "Quota finale infetta", "ru": "Итоговая доля заражённых", "ko": "최종 감염 비율"},
	"基准": {"en": "Baseline", "fr": "Référence", "de": "Basislinie", "es": "Referencia", "ja": "基準", "pt": "Referência", "it": "Riferimento", "ru": "Базовый уровень", "ko": "기준"},
	"趋肤": {"en": "Skin", "fr": "Peau", "de": "Haut", "es": "Piel", "ja": "表皮", "pt": "Pele", "it": "Pelle", "ru": "Скин", "ko": "표피"},
	"折射角": {"en": "Refraction Angle", "fr": "Angle de réfraction", "de": "Brechungswinkel", "es": "Ángulo de refracción", "ja": "屈折角", "pt": "Ângulo de refração", "it": "Angolo di rifrazione", "ru": "Угол преломления", "ko": "굴절각"},
	"网络": {"en": "Network", "fr": "Réseau", "de": "Netzwerk", "es": "Red", "ja": "ネットワーク", "pt": "Rede", "it": "Rete", "ru": "Сеть", "ko": "네트워크"},
	"网络密度": {"en": "Network Density", "fr": "Densité du réseau", "de": "Netzwerkdichte", "es": "Densidad de red", "ja": "ネットワーク密度", "pt": "Densidade da rede", "it": "Densità della rete", "ru": "Плотность сети", "ko": "네트워크 밀도"},
	"从众": {"en": "Conformity", "fr": "Conformité", "de": "Konformität", "es": "Conformidad", "ja": "同調", "pt": "Conformidade", "it": "Conformità", "ru": "Конформизм", "ko": "동조"},
	"上层": {"en": "Upper", "fr": "Supérieur", "de": "Ober", "es": "Superior", "ja": "上層", "pt": "Superior", "it": "Superiore", "ru": "Верхний", "ko": "상층"},
	"中层": {"en": "Middle", "fr": "Moyen", "de": "Mittel", "es": "Medio", "ja": "中層", "pt": "Médio", "it": "Medio", "ru": "Средний", "ko": "중층"},
	"下层": {"en": "Lower", "fr": "Inférieur", "de": "Unter", "es": "Inferior", "ja": "下層", "pt": "Inferior", "it": "Inferiore", "ru": "Нижний", "ko": "하층"},
	"抗拉强度": {"en": "Tensile Strength", "fr": "Résistance à la traction", "de": "Zugfestigkeit", "es": "Resistencia a la tracción", "ja": "引張強度", "pt": "Resistência à tração", "it": "Resistenza a trazione", "ru": "Прочность на разрыв", "ko": "인장 강도"},
	"穿越": {"en": "Crossover", "fr": "Croisement", "de": "Übergang", "es": "Cruce", "ja": "交差", "pt": "Cruzamento", "it": "Attraversamento", "ru": "Пересечение", "ko": "교차"},
	"共同": {"en": "Joint", "fr": "Conjoint", "de": "Gemeinsam", "es": "Conjunto", "ja": "共同", "pt": "Conjunto", "it": "Congiunto", "ru": "Совместный", "ko": "공동"},
	"共同猎鹿收益": {"en": "Joint Stag Payoff", "fr": "Gain conjoint du cerf", "de": "Gemeinsame Hirsch-Auszahlung", "es": "Pago conjunto del ciervo", "ja": "共同シカ利得", "pt": "Ganho conjunto do veado", "it": "Payoff congiunto del cervo", "ru": "Совместный выигрыш оленя", "ko": "공동 사슴 보수"},
	"独自": {"en": "Solo", "fr": "Seul", "de": "Allein", "es": "En solitario", "ja": "単独", "pt": "Sozinho", "it": "Da solo", "ru": "В одиночку", "ko": "단독"},
	"独自抓兔收益": {"en": "Solo Hare Payoff", "fr": "Gain solo du lièvre", "de": "Allein-Hasen-Auszahlung", "es": "Pago en solitario de la liebre", "ja": "単独ウサギ利得", "pt": "Ganho solo da lebre", "it": "Payoff solitario della lepre", "ru": "Одиночный выигрыш зайца", "ko": "단독 토끼 보수"},
	"地位": {"en": "Status", "fr": "Statut", "de": "Status", "es": "Estatus", "ja": "地位", "pt": "Status", "it": "Status", "ru": "Статус", "ko": "지위"},
	"主序": {"en": "Main-Sequence", "fr": "Séquence principale", "de": "Hauptreihen-", "es": "Secuencia principal", "ja": "主系列", "pt": "Sequência principal", "it": "Sequenza principale", "ru": "Главная последовательность", "ko": "주계열"},
	"村": {"en": "Village", "fr": "Village", "de": "Dorf", "es": "Pueblo", "ja": "村", "pt": "Aldeia", "it": "Villaggio", "ru": "Деревня", "ko": "마을"},
	"省会": {"en": "Provincial Capital", "fr": "Capitale provinciale", "de": "Provinzhauptstadt", "es": "Capital provincial", "ja": "省都", "pt": "Capital provincial", "it": "Capoluogo di provincia", "ru": "Столица провинции", "ko": "성도"},
	"人数": {"en": "People Count", "fr": "Nombre de personnes", "de": "Personenzahl", "es": "Número de personas", "ja": "人数", "pt": "Número de pessoas", "it": "Numero di persone", "ru": "Число людей", "ko": "인원수"},
	"迁移人数": {"en": "Migrants", "fr": "Migrants", "de": "Migranten", "es": "Migrantes", "ja": "移住者数", "pt": "Migrantes", "it": "Migranti", "ru": "Мигранты", "ko": "이주자 수"},
	"感知": {"en": "Perceived", "fr": "Perçu", "de": "Wahrgenommen", "es": "Percibido", "ja": "知覚", "pt": "Percebido", "it": "Percepito", "ru": "Воспринимаемый", "ko": "지각"},
	"沉降": {"en": "Settling", "fr": "Sédimentation", "de": "Absetzen", "es": "Sedimentación", "ja": "沈降", "pt": "Sedimentação", "it": "Sedimentazione", "ru": "Оседание", "ko": "침강"},
	"渗流量": {"en": "Seepage Flow", "fr": "Débit d'infiltration", "de": "Sickerstrom", "es": "Flujo de filtración", "ja": "浸透流量", "pt": "Fluxo de percolação", "it": "Portata di percolazione", "ru": "Расход просачивания", "ko": "침투 유량"},
	"国内": {"en": "Domestic", "fr": "National", "de": "Inländisch", "es": "Nacional", "ja": "国内", "pt": "Nacional", "it": "Nazionale", "ru": "Внутренний", "ko": "국내"},
	"国内价格水平": {"en": "Domestic Price Level", "fr": "Niveau de prix national", "de": "Inländisches Preisniveau", "es": "Nivel de precios nacional", "ja": "国内物価水準", "pt": "Nível de preços nacional", "it": "Livello dei prezzi nazionale", "ru": "Внутренний уровень цен", "ko": "국내 물가 수준"},
	"透射": {"en": "Transmission", "fr": "Transmission", "de": "Transmission", "es": "Transmisión", "ja": "透過", "pt": "Transmissão", "it": "Trasmissione", "ru": "Пропускание", "ko": "투과"},
	"处于": {"en": "In state", "fr": "Dans l'état", "de": "Im Zustand", "es": "En estado", "ja": "状態にある", "pt": "No estado", "it": "Nello stato", "ru": "В состоянии", "ko": "상태에"},
	"视向": {"en": "Radial", "fr": "Radial", "de": "Radial", "es": "Radial", "ja": "視線方向", "pt": "Radial", "it": "Radiale", "ru": "Лучевой", "ko": "시선 방향"},
	"视向速度振幅": {"en": "Radial Velocity Amplitude", "fr": "Amplitude de vitesse radiale", "de": "Radialgeschwindigkeitsamplitude", "es": "Amplitud de velocidad radial", "ja": "視線速度振幅", "pt": "Amplitude de velocidade radial", "it": "Ampiezza di velocità radiale", "ru": "Амплитуда лучевой скорости", "ko": "시선속도 진폭"},
	"在外": {"en": "Abroad", "fr": "À l'étranger", "de": "Im Ausland", "es": "En el extranjero", "ja": "在外", "pt": "No exterior", "it": "All'estero", "ru": "За границей", "ko": "해외 체류"},
	"回流": {"en": "Return Flow", "fr": "Flux de retour", "de": "Rückstrom", "es": "Flujo de retorno", "ja": "帰還流", "pt": "Fluxo de retorno", "it": "Flusso di ritorno", "ru": "Возвратный поток", "ko": "귀환 흐름"},
	"密度比": {"en": "Density Ratio", "fr": "Rapport de densité", "de": "Dichteverhältnis", "es": "Relación de densidad", "ja": "密度比", "pt": "Razão de densidade", "it": "Rapporto di densità", "ru": "Отношение плотностей", "ko": "밀도비"},
	"采样后": {"en": "After Sampling", "fr": "Après échantillonnage", "de": "Nach Abtastung", "es": "Tras muestreo", "ja": "標本化後", "pt": "Após amostragem", "it": "Dopo il campionamento", "ru": "После дискретизации", "ko": "표본화 후"},
	"采样后观测频率": {"en": "Observed Frequency after Sampling", "fr": "Fréquence observée après échantillonnage", "de": "Beobachtete Frequenz nach Abtastung", "es": "Frecuencia observada tras muestreo", "ja": "標本化後の観測周波数", "pt": "Frequência observada após amostragem", "it": "Frequenza osservata dopo il campionamento", "ru": "Наблюдаемая частота после дискретизации", "ko": "표본화 후 관측 주파수"},
	"奈奎斯特": {"en": "Nyquist", "fr": "Nyquist", "de": "Nyquist", "es": "Nyquist", "ja": "ナイキスト", "pt": "Nyquist", "it": "Nyquist", "ru": "Найквист", "ko": "나이퀴스트"},
	"十亿": {"en": "billion", "fr": "milliard", "de": "Milliarde", "es": "mil millones", "ja": "十億", "pt": "bilhão", "it": "miliardo", "ru": "миллиард", "ko": "십억"},
	"岩石": {"en": "Rock", "fr": "Roche", "de": "Gestein", "es": "Roca", "ja": "岩石", "pt": "Rocha", "it": "Roccia", "ru": "Порода", "ko": "암석"},
	"波": {"en": "Wave", "fr": "Onde", "de": "Welle", "es": "Onda", "ja": "波", "pt": "Onda", "it": "Onda", "ru": "Волна", "ko": "파"},
	"车流量": {"en": "Vehicle Flow", "fr": "Flux de véhicules", "de": "Fahrzeugstrom", "es": "Flujo vehicular", "ja": "交通流量", "pt": "Fluxo de veículos", "it": "Flusso veicolare", "ru": "Поток автомобилей", "ko": "차량 교통량"},
	"时长": {"en": "Duration", "fr": "Durée", "de": "Dauer", "es": "Duración", "ja": "時間長", "pt": "Duração", "it": "Durata", "ru": "Длительность", "ko": "지속시간"},
	"最优周期时长": {"en": "Optimal Cycle Duration", "fr": "Durée de cycle optimale", "de": "Optimale Zyklusdauer", "es": "Duración óptima del ciclo", "ja": "最適周期時間", "pt": "Duração ótima do ciclo", "it": "Durata ottimale del ciclo", "ru": "Оптимальная длительность цикла", "ko": "최적 주기 시간"},
	"教育成本": {"en": "Education Cost", "fr": "Coût d'éducation", "de": "Bildungskosten", "es": "Coste de educación", "ja": "教育コスト", "pt": "Custo de educação", "it": "Costo dell'istruzione", "ru": "Издержки образования", "ko": "교육 비용"},
	"低能力者": {"en": "Low-Ability", "fr": "Peu qualifié", "de": "Gering qualifiziert", "es": "Poco cualificado", "ja": "低能力者", "pt": "Baixa qualificação", "it": "Poco qualificato", "ru": "Низкоквалифицированный", "ko": "저능력자"},
	"分离均衡": {"en": "Separating Equilibrium", "fr": "Équilibre séparateur", "de": "Separationsgleichgewicht", "es": "Equilibrio separador", "ja": "分離均衡", "pt": "Equilíbrio separador", "it": "Equilibrio separatore", "ru": "Разделяющее равновесие", "ko": "분리 균형"},
	"教育阈值": {"en": "Education Threshold", "fr": "Seuil d'éducation", "de": "Bildungsschwelle", "es": "Umbral educativo", "ja": "教育閾値", "pt": "Limiar educacional", "it": "Soglia di istruzione", "ru": "Образовательный порог", "ko": "교육 임계값"},
	"无量纲": {"en": "dimensionless", "fr": "sans dimension", "de": "dimensionslos", "es": "adimensional", "ja": "無次元", "pt": "adimensional", "it": "adimensionale", "ru": "безразмерный", "ko": "무차원"},
	"蒙特卡洛期权价": {"en": "Monte Carlo Option Price", "fr": "Prix d'option de Monte-Carlo", "de": "Monte-Carlo-Optionspreis", "es": "Precio de opción de Monte Carlo", "ja": "モンテカルロオプション価格", "pt": "Preço de opção de Monte Carlo", "it": "Prezzo di opzione Monte Carlo", "ru": "Цена опциона Монте-Карло", "ko": "몬테카를로 옵션 가격"},
	"看涨期权损益": {"en": "Call Option Payoff", "fr": "Résultat d'option d'achat", "de": "Kaufoptionsergebnis", "es": "Resultado de opción de compra", "ja": "コールオプション損益", "pt": "Resultado de opção de compra", "it": "Risultato di opzione call", "ru": "Результат опциона колл", "ko": "콜옵션 손익"},
	"看跌期权损益": {"en": "Put Option Payoff", "fr": "Résultat d'option de vente", "de": "Verkaufsoptionsergebnis", "es": "Resultado de opción de venta", "ja": "プットオプション損益", "pt": "Resultado de opção de venda", "it": "Risultato di opzione put", "ru": "Результат опциона пут", "ko": "풋옵션 손익"},
	"下降": {"en": "Descent", "fr": "Descente", "de": "Abstieg", "es": "Descenso", "ja": "降下", "pt": "Descida", "it": "Discesa", "ru": "Снижение", "ko": "하강"},
	"终端下降速度": {"en": "Terminal Descent Velocity", "fr": "Vitesse de descente terminale", "de": "Endgeschwindigkeit", "es": "Velocidad terminal de descenso", "ja": "終端降下速度", "pt": "Velocidade terminal de descida", "it": "Velocità terminale di discesa", "ru": "Конечная скорость снижения", "ko": "종단 하강 속도"},
	"光电子": {"en": "Photoelectron", "fr": "Photoélectron", "de": "Photoelektron", "es": "Fotoelectrón", "ja": "光電子", "pt": "Fotoelétron", "it": "Fotoelettrone", "ru": "Фотоэлектрон", "ko": "광전자"},
	"辐亮度": {"en": "Radiance", "fr": "Luminance énergétique", "de": "Strahldichte", "es": "Radiancia", "ja": "放射輝度", "pt": "Radiância", "it": "Radianza", "ru": "Энергетическая яркость", "ko": "복사휘도"},
	"光谱辐亮度": {"en": "Spectral Radiance", "fr": "Luminance spectrale", "de": "Spektrale Strahldichte", "es": "Radiancia espectral", "ja": "分光放射輝度", "pt": "Radiância espectral", "it": "Radianza spettrale", "ru": "Спектральная яркость", "ko": "분광 복사휘도"},
	"事件": {"en": "Event", "fr": "Événement", "de": "Ereignis", "es": "Evento", "ja": "イベント", "pt": "Evento", "it": "Evento", "ru": "Событие", "ko": "사건"},
	"事件次数": {"en": "Event Count", "fr": "Nombre d'événements", "de": "Ereigniszahl", "es": "Número de eventos", "ja": "事象回数", "pt": "Número de eventos", "it": "Numero di eventi", "ru": "Число событий", "ko": "사건 횟수"},
	"渗流": {"en": "Seepage", "fr": "Infiltration", "de": "Sickerströmung", "es": "Filtración", "ja": "浸透流", "pt": "Percolação", "it": "Percolazione", "ru": "Просачивание", "ko": "침투류"},
	"风险": {"en": "Risk", "fr": "Risque", "de": "Risiko", "es": "Riesgo", "ja": "リスク", "pt": "Risco", "it": "Rischio", "ru": "Риск", "ko": "위험"},
	"价格水平": {"en": "Price Level", "fr": "Niveau de prix", "de": "Preisniveau", "es": "Nivel de precios", "ja": "物価水準", "pt": "Nível de preços", "it": "Livello dei prezzi", "ru": "Уровень цен", "ko": "물가 수준"},
	"隐含": {"en": "Implied", "fr": "Implicite", "de": "Implizit", "es": "Implícito", "ja": "インプライド", "pt": "Implícito", "it": "Implicito", "ru": "Подразумеваемый", "ko": "내재"},
	"环向": {"en": "Hoop", "fr": "Circonférentiel", "de": "Umfangs-", "es": "Circunferencial", "ja": "周方向", "pt": "Circunferencial", "it": "Circonferenziale", "ru": "Окружной", "ko": "원주 방향"},
	"轴向": {"en": "Axial", "fr": "Axial", "de": "Axial", "es": "Axial", "ja": "軸方向", "pt": "Axial", "it": "Assiale", "ru": "Осевой", "ko": "축 방향"},
	"富有弹性需求": {"en": "Elastic Demand", "fr": "Demande élastique", "de": "Elastische Nachfrage", "es": "Demanda elástica", "ja": "弾力的需要", "pt": "Demanda elástica", "it": "Domanda elastica", "ru": "Эластичный спрос", "ko": "탄력적 수요"},
	"缺乏弹性需求": {"en": "Inelastic Demand", "fr": "Demande inélastique", "de": "Unelastische Nachfrage", "es": "Demanda inelástica", "ja": "非弾力的需要", "pt": "Demanda inelástica", "it": "Domanda anelastica", "ru": "Неэластичный спрос", "ko": "비탄력적 수요"},
	"客观": {"en": "Objective", "fr": "Objectif", "de": "Objektiv", "es": "Objetivo", "ja": "客観", "pt": "Objetivo", "it": "Oggettivo", "ru": "Объективный", "ko": "객관적"},
	"前进": {"en": "Forward", "fr": "Vers l'avant", "de": "Vorwärts", "es": "Hacia delante", "ja": "前進", "pt": "Avanço", "it": "Avanti", "ru": "Вперёд", "ko": "전진"},
	"正应力": {"en": "Normal Stress", "fr": "Contrainte normale", "de": "Normalspannung", "es": "Tensión normal", "ja": "垂直応力", "pt": "Tensão normal", "it": "Tensione normale", "ru": "Нормальное напряжение", "ko": "수직 응력"},
	"剪应力": {"en": "Shear Stress", "fr": "Contrainte de cisaillement", "de": "Schubspannung", "es": "Esfuerzo cortante", "ja": "せん断応力", "pt": "Tensão de cisalhamento", "it": "Sforzo di taglio", "ru": "Касательное напряжение", "ko": "전단 응력"},
	"需求": {"en": "Demand", "fr": "Demande", "de": "Nachfrage", "es": "Demanda", "ja": "需要", "pt": "Demanda", "it": "Domanda", "ru": "Спрос", "ko": "수요"},
	"需求弹性": {"en": "Demand Elasticity", "fr": "Élasticité de la demande", "de": "Nachfrageelastizität", "es": "Elasticidad de la demanda", "ja": "需要弾力性", "pt": "Elasticidade da demanda", "it": "Elasticità della domanda", "ru": "Эластичность спроса", "ko": "수요 탄력성"},
	"蒙特卡洛期权价格": {"en": "Monte Carlo Option Price", "fr": "Prix d'option de Monte-Carlo", "de": "Monte-Carlo-Optionspreis", "es": "Precio de opción de Monte Carlo", "ja": "モンテカルロオプション価格", "pt": "Preço de opção de Monte Carlo", "it": "Prezzo di opzione Monte Carlo", "ru": "Цена опциона Монте-Карло", "ko": "몬테카를로 옵션 가격"},
	"蒙特卡洛": {"en": "Monte Carlo", "fr": "Monte-Carlo", "de": "Monte-Carlo", "es": "Monte Carlo", "ja": "モンテカルロ", "pt": "Monte Carlo", "it": "Monte Carlo", "ru": "Монте-Карло", "ko": "몬테카를로"},
	"蒙特卡洛 π 估计": {"en": "Monte Carlo π Estimate", "fr": "Estimation de π par Monte-Carlo", "de": "Monte-Carlo-π-Schätzung", "es": "Estimación de π de Monte Carlo", "ja": "モンテカルロπ推定", "pt": "Estimativa de π de Monte Carlo", "it": "Stima di π Monte Carlo", "ru": "Оценка π методом Монте-Карло", "ko": "몬테카를로 π 추정"},
	"移除": {"en": "Remove", "fr": "Retirer", "de": "Entfernen", "es": "Eliminar", "ja": "除去", "pt": "Remover", "it": "Rimuovere", "ru": "Удаление", "ko": "제거"},
	"节点": {"en": "Node", "fr": "Nœud", "de": "Knoten", "es": "Nodo", "ja": "ノード", "pt": "Nó", "it": "Nodo", "ru": "Узел", "ko": "노드"},
	"后": {"en": "after", "fr": "après", "de": "nach", "es": "tras", "ja": "後", "pt": "após", "it": "dopo", "ru": "после", "ko": "후"},
	"随机故障后巨分量": {"en": "Giant Component after Random Failure", "fr": "Composante géante après panne aléatoire", "de": "Riesenkomponente nach Zufallsausfall", "es": "Componente gigante tras fallo aleatorio", "ja": "ランダム故障後の巨大成分", "pt": "Componente gigante após falha aleatória", "it": "Componente gigante dopo guasto casuale", "ru": "Гигантская компонента после случайного отказа", "ko": "무작위 고장 후 거대 연결요소"},
	"蓄意攻击后巨分量": {"en": "Giant Component after Targeted Attack", "fr": "Composante géante après attaque ciblée", "de": "Riesenkomponente nach gezieltem Angriff", "es": "Componente gigante tras ataque dirigido", "ja": "意図的攻撃後の巨大成分", "pt": "Componente gigante após ataque direcionado", "it": "Componente gigante dopo attacco mirato", "ru": "Гигантская компонента после целевой атаки", "ko": "표적 공격 후 거대 연결요소"},
	"混叠": {"en": "Aliasing", "fr": "Repliement", "de": "Aliasing", "es": "Aliasing", "ja": "エイリアシング", "pt": "Aliasing", "it": "Aliasing", "ru": "Алиасинг", "ko": "앨리어싱"},
	"混叠频率": {"en": "Alias Frequency", "fr": "Fréquence de repliement", "de": "Alias-Frequenz", "es": "Frecuencia de aliasing", "ja": "エイリアス周波数", "pt": "Frequência de aliasing", "it": "Frequenza di aliasing", "ru": "Частота алиасинга", "ko": "앨리어스 주파수"},
	"观测器": {"en": "Observer", "fr": "Observateur", "de": "Beobachter", "es": "Observador", "ja": "観測器", "pt": "Observador", "it": "Osservatore", "ru": "Наблюдатель", "ko": "관측기"},
	"洋壳": {"en": "Oceanic Crust", "fr": "Croûte océanique", "de": "Ozeanische Kruste", "es": "Corteza oceánica", "ja": "海洋地殻", "pt": "Crosta oceânica", "it": "Crosta oceanica", "ru": "Океаническая кора", "ko": "해양 지각"},
	"反馈": {"en": "Feedback", "fr": "Rétroaction", "de": "Rückkopplung", "es": "Retroalimentación", "ja": "帰還", "pt": "Realimentação", "it": "Retroazione", "ru": "Обратная связь", "ko": "피드백"},
	"轮次": {"en": "Rounds", "fr": "Manches", "de": "Runden", "es": "Rondas", "ja": "ラウンド", "pt": "Rodadas", "it": "Round", "ru": "Раунды", "ko": "라운드"},
	"交流": {"en": "Communication", "fr": "Échange", "de": "Austausch", "es": "Intercambio", "ja": "交流", "pt": "Troca", "it": "Scambio", "ru": "Обмен", "ko": "교류"},
	"包层": {"en": "Cladding", "fr": "Gaine", "de": "Mantel", "es": "Revestimiento", "ja": "クラッド", "pt": "Casca", "it": "Mantello", "ru": "Оболочка", "ko": "클래딩"},
	"损益": {"en": "Payoff", "fr": "Résultat", "de": "Ergebnis", "es": "Resultado", "ja": "損益", "pt": "Resultado", "it": "Risultato", "ru": "Результат", "ko": "손익"},
	"看跌期权": {"en": "Put Option", "fr": "Option de vente", "de": "Verkaufsoption", "es": "Opción de venta", "ja": "プットオプション", "pt": "Opção de venda", "it": "Opzione put", "ru": "Опцион пут", "ko": "풋옵션"},
	"氧化膜": {"en": "Oxide Film", "fr": "Film d'oxyde", "de": "Oxidschicht", "es": "Película de óxido", "ja": "酸化膜", "pt": "Filme de óxido", "it": "Film di ossido", "ru": "Оксидная плёнка", "ko": "산화막"},
	"终端": {"en": "Terminal", "fr": "Terminal", "de": "End-", "es": "Terminal", "ja": "終端", "pt": "Terminal", "it": "Terminale", "ru": "Конечный", "ko": "종단"},
	"移除比例": {"en": "Removal Ratio", "fr": "Taux de retrait", "de": "Entfernungsanteil", "es": "Proporción de eliminación", "ja": "除去割合", "pt": "Proporção de remoção", "it": "Quota di rimozione", "ru": "Доля удаления", "ko": "제거 비율"},
	"光频率": {"en": "Optical Frequency", "fr": "Fréquence optique", "de": "Optische Frequenz", "es": "Frecuencia óptica", "ja": "光周波数", "pt": "Frequência óptica", "it": "Frequenza ottica", "ru": "Оптическая частота", "ko": "광 주파수"},
	"按度排序的名次": {"en": "Rank by Degree", "fr": "Rang par degré", "de": "Rang nach Grad", "es": "Puesto por grado", "ja": "次数順順位", "pt": "Posição por grau", "it": "Posizione per grado", "ru": "Ранг по степени", "ko": "차수순 순위"},
	"按": {"en": "by", "fr": "par", "de": "nach", "es": "por", "ja": "で", "pt": "por", "it": "per", "ru": "по", "ko": "로"},
	"的": {"en": "of", "fr": "de", "de": "von", "es": "de", "ja": "の", "pt": "de", "it": "di", "ru": "—", "ko": "의"},
	"上界": {"en": "Upper Bound", "fr": "Borne supérieure", "de": "Obergrenze", "es": "Límite superior", "ja": "上界", "pt": "Limite superior", "it": "Limite superiore", "ru": "Верхняя граница", "ko": "상한"},
	"下界": {"en": "Lower Bound", "fr": "Borne inférieure", "de": "Untergrenze", "es": "Límite inferior", "ja": "下界", "pt": "Limite inferior", "it": "Limite inferiore", "ru": "Нижняя граница", "ko": "하한"},
	"诱导阻力": {"en": "Induced Drag", "fr": "Traînée induite", "de": "Induzierter Widerstand", "es": "Arrastre inducido", "ja": "誘導抗力", "pt": "Arrasto induzido", "it": "Resistenza indotta", "ru": "Индуктивное сопротивление", "ko": "유도 항력"},
	"有": {"en": "With", "fr": "Avec", "de": "Mit", "es": "Con", "ja": "あり", "pt": "Com", "it": "Con", "ru": "С", "ko": "있음"},
	"积分饱和": {"en": "Integral Windup", "fr": "Saturation intégrale", "de": "Integral-Windup", "es": "Saturación integral", "ja": "積分飽和", "pt": "Saturação integral", "it": "Saturazione integrale", "ru": "Интегральное насыщение", "ko": "적분 와인드업"},
	"抗": {"en": "Anti", "fr": "Anti", "de": "Anti", "es": "Anti", "ja": "抗", "pt": "Anti", "it": "Anti", "ru": "Анти", "ko": "안티"},
	"净迁入率": {"en": "Net Colonization Rate", "fr": "Taux de colonisation net", "de": "Netto-Kolonisierungsrate", "es": "Tasa neta de colonización", "ja": "純移入率", "pt": "Taxa líquida de colonização", "it": "Tasso netto di colonizzazione", "ru": "Чистая скорость колонизации", "ko": "순이입률"},
	"针锋相对": {"en": "Tit-for-Tat", "fr": "Donnant-donnant", "de": "Tit-for-Tat", "es": "Toma y daca", "ja": "しっぺ返し", "pt": "Olho por olho", "it": "Tit-for-tat", "ru": "Око за око", "ko": "맞대응"},
	"平均收益": {"en": "Mean Payoff", "fr": "Gain moyen", "de": "Mittlere Auszahlung", "es": "Pago medio", "ja": "平均利得", "pt": "Ganho médio", "it": "Payoff medio", "ru": "Средний выигрыш", "ko": "평균 보수"},
	"总是": {"en": "Always", "fr": "Toujours", "de": "Immer", "es": "Siempre", "ja": "常に", "pt": "Sempre", "it": "Sempre", "ru": "Всегда", "ko": "항상"},
	"收入增量": {"en": "Income Increment", "fr": "Incément de revenu", "de": "Einkommenszuwachs", "es": "Incremento de ingreso", "ja": "所得増分", "pt": "Incremento de renda", "it": "Incremento di reddito", "ru": "Прирост дохода", "ko": "소득 증분"},
	"动态规划": {"en": "Dynamic Programming", "fr": "Programmation dynamique", "de": "Dynamische Programmierung", "es": "Programación dinámica", "ja": "動的計画法", "pt": "Programação dinâmica", "it": "Programmazione dinamica", "ru": "Динамическое программирование", "ko": "동적 계획법"},
	"单件": {"en": "Per Item", "fr": "Par article", "de": "Pro Stück", "es": "Por unidad", "ja": "1個当たり", "pt": "Por item", "it": "Per pezzo", "ru": "За штуку", "ko": "개당"},
	"配送": {"en": "Delivery", "fr": "Livraison", "de": "Lieferung", "es": "Reparto", "ja": "配送", "pt": "Entrega", "it": "Consegna", "ru": "Доставка", "ko": "배송"},
	"总体": {"en": "Overall", "fr": "Global", "de": "Gesamt", "es": "Global", "ja": "全体", "pt": "Geral", "it": "Complessivo", "ru": "Общий", "ko": "전체"},
	"侵入体": {"en": "Intrusion", "fr": "Intrusion", "de": "Intrusion", "es": "Intrusión", "ja": "貫入岩体", "pt": "Intrusão", "it": "Intrusione", "ru": "Интрузия", "ko": "관입체"},
	"冷却": {"en": "Cooling", "fr": "Refroidissement", "de": "Abkühlung", "es": "Enfriamiento", "ja": "冷却", "pt": "Resfriamento", "it": "Raffreddamento", "ru": "Охлаждение", "ko": "냉각"},
	"活跃": {"en": "Active", "fr": "Actif", "de": "Aktiv", "es": "Activo", "ja": "アクティブ", "pt": "Ativo", "it": "Attivo", "ru": "Активный", "ko": "활성"},
	"沉睡": {"en": "Dormant", "fr": "Dormant", "de": "Ruhend", "es": "Inactivo", "ja": "休眠", "pt": "Dormente", "it": "Dormiente", "ru": "Спящий", "ko": "휴면"},
	"流失": {"en": "Churned", "fr": "Perdu", "de": "Abgewandert", "es": "Perdido", "ja": "離脱", "pt": "Perdido", "it": "Perso", "ru": "Ушедший", "ko": "이탈"},
	"选择": {"en": "Choice", "fr": "Choix", "de": "Wahl", "es": "Elección", "ja": "選択", "pt": "Escolha", "it": "Scelta", "ru": "Выбор", "ko": "선택"},
	"组分": {"en": "Component", "fr": "Composant", "de": "Komponente", "es": "Componente", "ja": "成分", "pt": "Componente", "it": "Componente", "ru": "Компонент", "ko": "성분"},
	"公交": {"en": "Transit", "fr": "Transport en commun", "de": "ÖPNV", "es": "Transporte público", "ja": "公共交通", "pt": "Transporte público", "it": "Trasporto pubblico", "ru": "Общественный транспорт", "ko": "대중교통"},
	"小汽车": {"en": "Car", "fr": "Voiture", "de": "Pkw", "es": "Coche", "ja": "乗用車", "pt": "Carro", "it": "Auto", "ru": "Автомобиль", "ko": "승용차"},
	"‰": {"en": "‰", "fr": "‰", "de": "‰", "es": "‰", "ja": "‰", "pt": "‰", "it": "‰", "ru": "‰", "ko": "‰"},
	"匝数比": {"en": "Turns Ratio", "fr": "Rapport de spires", "de": "Windungsverhältnis", "es": "Relación de espiras", "ja": "巻数比", "pt": "Razão de espiras", "it": "Rapporto di spire", "ru": "Коэфф. трансформации", "ko": "권수비"},
	"供给总量": {"en": "Total Supply", "fr": "Offre totale", "de": "Gesamtangebot", "es": "Oferta total", "ja": "総供給量", "pt": "Oferta total", "it": "Offerta totale", "ru": "Общее предложение", "ko": "총 공급량"},
	"按度数排序的名次": {"en": "Rank by Degree", "fr": "Rang par degré", "de": "Rang nach Grad", "es": "Puesto por grado", "ja": "次数順の順位", "pt": "Posição por grau", "it": "Posizione per grado", "ru": "Ранг по степени", "ko": "차수순 순위"},
	"风化速率": {"en": "Weathering Rate", "fr": "Taux d'altération", "de": "Verwitterungsrate", "es": "Tasa de meteorización", "ja": "風化速度", "pt": "Taxa de intemperismo", "it": "Tasso di alterazione", "ru": "Скорость выветривания", "ko": "풍화 속도"},
	"三角": {"en": "Triangular", "fr": "Triangulaire", "de": "Dreieckig", "es": "Triangular", "ja": "三角", "pt": "Triangular", "it": "Triangolare", "ru": "Треугольный", "ko": "삼각"},
	"距": {"en": "from", "fr": "depuis", "de": "von", "es": "desde", "ja": "から", "pt": "de", "it": "da", "ru": "от", "ko": "에서"},
	"距静止板位置": {"en": "From Static Plate", "fr": "Depuis la plaque fixe", "de": "Von der festen Platte", "es": "Desde la placa fija", "ja": "静止板から", "pt": "Da placa fixa", "it": "Dalla piastra fissa", "ru": "От неподвижной пластины", "ko": "정지판에서"},
	"工期": {"en": "Duration", "fr": "Durée", "de": "Dauer", "es": "Duración", "ja": "工期", "pt": "Duração", "it": "Durata", "ru": "Длительность", "ko": "공기"},
	"工期标准差": {"en": "Duration Std", "fr": "Écart type de durée", "de": "Dauer-Standardabweichung", "es": "Desviación de duración", "ja": "工期標準偏差", "pt": "Desvio de duração", "it": "Deviazione della durata", "ru": "СКО длительности", "ko": "공기 표준편차"},
	"积极": {"en": "Positive", "fr": "Positif", "de": "Positiv", "es": "Positivo", "ja": "ポジティブ", "pt": "Positivo", "it": "Positivo", "ru": "Позитивный", "ko": "긍정"},
	"情绪": {"en": "Emotion", "fr": "Émotion", "de": "Emotion", "es": "Emoción", "ja": "感情", "pt": "Emoção", "it": "Emozione", "ru": "Эмоция", "ko": "감정"},
	"积极情绪比例": {"en": "Positive Emotion Share", "fr": "Part d'émotions positives", "de": "Anteil positiver Emotionen", "es": "Proporción de emoción positiva", "ja": "ポジティブ感情割合", "pt": "Participação de emoção positiva", "it": "Quota di emozioni positive", "ru": "Доля позитивных эмоций", "ko": "긍정 감정 비율"},
	"连通图": {"en": "Connected Graph", "fr": "Graphe connexe", "de": "Zusammenhängender Graph", "es": "Grafo conexo", "ja": "連結グラフ", "pt": "Grafo conexo", "it": "Grafo connesso", "ru": "Связный граф", "ko": "연결 그래프"},
	"应力幅": {"en": "Stress Amplitude", "fr": "Amplitude de contrainte", "de": "Spannungsamplitude", "es": "Amplitud de tensión", "ja": "応力振幅", "pt": "Amplitude de tensão", "it": "Ampiezza di sollecitazione", "ru": "Амплитуда напряжения", "ko": "응력 진폭"},
	"疲劳寿命": {"en": "Fatigue Life", "fr": "Durée de vie en fatigue", "de": "Ermüdungslebensdauer", "es": "Vida a fatiga", "ja": "疲労寿命", "pt": "Vida em fadiga", "it": "Vita a fatica", "ru": "Усталостная долговечность", "ko": "피로 수명"},
	"列": {"en": "Column", "fr": "Colonne", "de": "Spalte", "es": "Columna", "ja": "列", "pt": "Coluna", "it": "Colonna", "ru": "Столбец", "ko": "열"},
	"行": {"en": "Row", "fr": "Ligne", "de": "Zeile", "es": "Fila", "ja": "行", "pt": "Linha", "it": "Riga", "ru": "Строка", "ko": "행"},
	"物质平衡": {"en": "Mass Balance", "fr": "Bilan de masse", "de": "Massenbilanz", "es": "Balance de masa", "ja": "物質収支", "pt": "Balanço de massa", "it": "Bilancio di massa", "ru": "Материальный баланс", "ko": "물질 수지"},
	"迁移流": {"en": "Migration Flow", "fr": "Flux migratoire", "de": "Migrationsstrom", "es": "Flujo migratorio", "ja": "移住フロー", "pt": "Fluxo migratório", "it": "Flusso migratorio", "ru": "Миграционный поток", "ko": "이주 흐름"},
	"辐射强迫": {"en": "Radiative Forcing", "fr": "Forçage radiatif", "de": "Strahlungsantrieb", "es": "Forzamiento radiativo", "ja": "放射強制力", "pt": "Forçamento radiativo", "it": "Forzante radiativo", "ru": "Радиационное воздействие", "ko": "복사 강제력"},
	"年发生次数": {"en": "Annual Occurrences", "fr": "Occurrences annuelles", "de": "Jährliche Ereignisse", "es": "Ocurrencias anuales", "ja": "年間発生回数", "pt": "Ocorrências anuais", "it": "Occorrenze annuali", "ru": "Годовое число событий", "ko": "연간 발생 횟수"},
	"霍尔": {"en": "Hall", "fr": "Hall", "de": "Hall", "es": "Hall", "ja": "ホール", "pt": "Hall", "it": "Hall", "ru": "Холл", "ko": "홀"},
	"冲突": {"en": "Conflict", "fr": "Conflit", "de": "Konflikt", "es": "Conflicto", "ja": "衝突", "pt": "Conflito", "it": "Conflitto", "ru": "Конфликт", "ko": "갈등"},
	"鹰": {"en": "Hawk", "fr": "Faucon", "de": "Falke", "es": "Halcón", "ja": "タカ", "pt": "Falcão", "it": "Falco", "ru": "Ястреб", "ko": "매"},
	"鸽": {"en": "Dove", "fr": "Colombe", "de": "Taube", "es": "Paloma", "ja": "ハト", "pt": "Pomba", "it": "Colomba", "ru": "Голубь", "ko": "비둘기"},
	"家庭": {"en": "Household", "fr": "Ménage", "de": "Haushalt", "es": "Hogar", "ja": "世帯", "pt": "Domicílio", "it": "Famiglia", "ru": "Домохозяйство", "ko": "가구"},
	"平均家庭人口": {"en": "Mean Household Size", "fr": "Taille moyenne des ménages", "de": "Mittlere Haushaltsgröße", "es": "Tamaño medio del hogar", "ja": "平均世帯人数", "pt": "Tamanho médio do domicílio", "it": "Dimensione media familiare", "ru": "Средний размер домохозяйства", "ko": "평균 가구 인구"},
	"上能级": {"en": "Upper Energy Level", "fr": "Niveau d'énergie supérieur", "de": "Oberes Energieniveau", "es": "Nivel de energía superior", "ja": "上準位", "pt": "Nível de energia superior", "it": "Livello energetico superiore", "ru": "Верхний энергоуровень", "ko": "상위 에너지 준위"},
	"谱线": {"en": "Spectral Line", "fr": "Raie spectrale", "de": "Spektrallinie", "es": "Línea espectral", "ja": "スペクトル線", "pt": "Linha espectral", "it": "Riga spettrale", "ru": "Спектральная линия", "ko": "스펙트럼선"},
	"蒸发": {"en": "Evaporation", "fr": "Évaporation", "de": "Verdunstung", "es": "Evaporación", "ja": "蒸発", "pt": "Evaporação", "it": "Evaporazione", "ru": "Испарение", "ko": "증발"},
	"相对值": {"en": "Relative Value", "fr": "Valeur relative", "de": "Relativer Wert", "es": "Valor relativo", "ja": "相対値", "pt": "Valor relativo", "it": "Valore relativo", "ru": "Относительное значение", "ko": "상대값"},
	"蒸发速率": {"en": "Evaporation Rate", "fr": "Taux d'évaporation", "de": "Verdunstungsrate", "es": "Tasa de evaporación", "ja": "蒸発速度", "pt": "Taxa de evaporação", "it": "Tasso di evaporazione", "ru": "Скорость испарения", "ko": "증발 속도"},
	"练习": {"en": "Trials", "fr": "Essais", "de": "Übungen", "es": "Pruebas", "ja": "試行", "pt": "Tentativas", "it": "Prove", "ru": "Попытки", "ko": "시행"},
	"猎物": {"en": "Prey", "fr": "Proie", "de": "Beute", "es": "Presa", "ja": "被食者", "pt": "Presa", "it": "Preda", "ru": "Жертва", "ko": "먹이"},
	"月份": {"en": "Month", "fr": "Mois", "de": "Monat", "es": "Mes", "ja": "月", "pt": "Mês", "it": "Mese", "ru": "Месяц", "ko": "월"},
	"名次": {"en": "Rank", "fr": "Rang", "de": "Rang", "es": "Puesto", "ja": "順位", "pt": "Posição", "it": "Posizione", "ru": "Ранг", "ko": "순위"},
	"排序": {"en": "Sorting", "fr": "Tri", "de": "Sortierung", "es": "Ordenación", "ja": "並べ替え", "pt": "Ordenação", "it": "Ordinamento", "ru": "Сортировка", "ko": "정렬"},
	"风化": {"en": "Weathering", "fr": "Altération", "de": "Verwitterung", "es": "Meteorización", "ja": "風化", "pt": "Intemperismo", "it": "Alterazione", "ru": "Выветривание", "ko": "풍화"},
	"市场": {"en": "Market", "fr": "Marché", "de": "Markt", "es": "Mercado", "ja": "市場", "pt": "Mercado", "it": "Mercato", "ru": "Рынок", "ko": "시장"},
	"碳链": {"en": "Carbon Chain", "fr": "Chaîne carbonée", "de": "Kohlenstoffkette", "es": "Cadena de carbono", "ja": "炭素鎖", "pt": "Cadeia de carbono", "it": "Catena di carbonio", "ru": "Углеродная цепь", "ko": "탄소 사슬"},
	"社团": {"en": "Community", "fr": "Communauté", "de": "Gemeinschaft", "es": "Comunidad", "ja": "コミュニティ", "pt": "Comunidade", "it": "Comunità", "ru": "Сообщество", "ko": "커뮤니티"},
	"连边": {"en": "Edges", "fr": "Arêtes", "de": "Kanten", "es": "Aristas", "ja": "エッジ", "pt": "Arestas", "it": "Archi", "ru": "Рёбра", "ko": "간선"},
	"散射角": {"en": "Scattering Angle", "fr": "Angle de diffusion", "de": "Streuwinkel", "es": "Ángulo de dispersión", "ja": "散乱角", "pt": "Ângulo de espalhamento", "it": "Angolo di scattering", "ru": "Угол рассеяния", "ko": "산란각"},
	"偏移": {"en": "Shift", "fr": "Décalage", "de": "Verschiebung", "es": "Desplazamiento", "ja": "シフト", "pt": "Desvio", "it": "Spostamento", "ru": "Сдвиг", "ko": "편이"},
	"半宽": {"en": "Half-Width", "fr": "Demi-largeur", "de": "Halbwertsbreite", "es": "Semianchura", "ja": "半値幅", "pt": "Meia-largura", "it": "Semilarghezza", "ru": "Полуширина", "ko": "반치폭"},
	"稳态": {"en": "Steady-State", "fr": "Stationnaire", "de": "Stationär", "es": "Estacionario", "ja": "定常", "pt": "Estacionário", "it": "Stazionario", "ru": "Установившийся", "ko": "정상상태"},
	"潜在": {"en": "Potential", "fr": "Potentiel", "de": "Potenziell", "es": "Potencial", "ja": "潜在", "pt": "Potencial", "it": "Potenziale", "ru": "Потенциальный", "ko": "잠재"},
	"活动": {"en": "Activity", "fr": "Activité", "de": "Aktivität", "es": "Actividad", "ja": "活動", "pt": "Atividade", "it": "Attività", "ru": "Деятельность", "ko": "활동"},
	"海表面": {"en": "Sea Surface", "fr": "Surface de la mer", "de": "Meeresoberfläche", "es": "Superficie del mar", "ja": "海表面", "pt": "Superfície do mar", "it": "Superficie del mare", "ru": "Поверхность моря", "ko": "해표면"},
	"声源数量": {"en": "Source Count", "fr": "Nombre de sources", "de": "Quellenzahl", "es": "Número de fuentes", "ja": "音源数", "pt": "Número de fontes", "it": "Numero di sorgenti", "ru": "Число источников", "ko": "음원 수"},
	"声级": {"en": "Sound Level", "fr": "Niveau sonore", "de": "Schallpegel", "es": "Nivel sonoro", "ja": "音響レベル", "pt": "Nível sonoro", "it": "Livello sonoro", "ru": "Уровень звука", "ko": "음압 준위"},
	"总声级": {"en": "Total Sound Level", "fr": "Niveau sonore total", "de": "Gesamtschallpegel", "es": "Nivel sonoro total", "ja": "総音響レベル", "pt": "Nível sonoro total", "it": "Livello sonoro totale", "ru": "Общий уровень звука", "ko": "총 음압 준위"},
	"方案": {"en": "Plan", "fr": "Plan", "de": "Plan", "es": "Plan", "ja": "案", "pt": "Plano", "it": "Piano", "ru": "План", "ko": "방안"},
	"期望值": {"en": "Expected Value", "fr": "Espérance", "de": "Erwartungswert", "es": "Valor esperado", "ja": "期待値", "pt": "Valor esperado", "it": "Valore atteso", "ru": "Мат. ожидание", "ko": "기댓값"},
	"观望": {"en": "Wait-and-See", "fr": "Attentiste", "de": "Abwartend", "es": "Expectante", "ja": "静観", "pt": "Expectante", "it": "Attendista", "ru": "Выжидательный", "ko": "관망"},
	"延迟": {"en": "Delay", "fr": "Retard", "de": "Verzögerung", "es": "Retraso", "ja": "遅延", "pt": "Atraso", "it": "Ritardo", "ru": "Задержка", "ko": "지연"},
	"捐赠": {"en": "Donation", "fr": "Don", "de": "Spende", "es": "Donación", "ja": "寄付", "pt": "Doação", "it": "Donazione", "ru": "Пожертвование", "ko": "기부"},
	"变动": {"en": "Change", "fr": "Variation", "de": "Änderung", "es": "Cambio", "ja": "変動", "pt": "Variação", "it": "Variazione", "ru": "Изменение", "ko": "변동"},
	"精确": {"en": "Exact", "fr": "Exact", "de": "Exakt", "es": "Exacto", "ja": "正確", "pt": "Exato", "it": "Esatto", "ru": "Точный", "ko": "정확"},
	"近似": {"en": "Approximation", "fr": "Approximation", "de": "Näherung", "es": "Aproximación", "ja": "近似", "pt": "Aproximação", "it": "Approssimazione", "ru": "Приближение", "ko": "근사"},
	"社团间连边": {"en": "Inter-Community Edges", "fr": "Arêtes inter-communautés", "de": "Kanten zwischen Gemeinschaften", "es": "Aristas intercomunitarias", "ja": "コミュニティ間エッジ", "pt": "Arestas intercomunidades", "it": "Archi inter-comunità", "ru": "Рёбра между сообществами", "ko": "커뮤니티 간 간선"},
	"波长偏移": {"en": "Wavelength Shift", "fr": "Décalage de longueur d'onde", "de": "Wellenlängenverschiebung", "es": "Desplazamiento de longitud de onda", "ja": "波長シフト", "pt": "Desvio de comprimento de onda", "it": "Spostamento di lunghezza d'onda", "ru": "Сдвиг длины волны", "ko": "파장 편이"},
	"置信区间半宽": {"en": "CI Half-Width", "fr": "Demi-largeur de l'IC", "de": "Halbwertsbreite des KI", "es": "Semianchura del IC", "ja": "信頼区間半幅", "pt": "Meia-largura do IC", "it": "Semilarghezza dell'IC", "ru": "Полуширина ДИ", "ko": "신뢰구간 반치폭"},
	"折射率比": {"en": "Refractive Index Ratio", "fr": "Rapport d'indices de réfraction", "de": "Brechungsindexverhältnis", "es": "Relación de índices de refracción", "ja": "屈折率比", "pt": "Razão de índices de refração", "it": "Rapporto di indici di rifrazione", "ru": "Отношение показателей преломления", "ko": "굴절률 비"},
	"活动工期标准差": {"en": "Activity Duration Std", "fr": "Écart type de durée d'activité", "de": "Standardabweichung der Aktivitätsdauer", "es": "Desviación de duración de actividad", "ja": "活動工期標準偏差", "pt": "Desvio da duração da atividade", "it": "Deviazione della durata dell'attività", "ru": "СКО длительности работ", "ko": "활동 공기 표준편차"},
	"最大潜在风速": {"en": "Max Potential Wind Speed", "fr": "Vitesse de vent potentielle max", "de": "Max. potenzielle Windgeschwindigkeit", "es": "Velocidad potencial máx. del viento", "ja": "最大潜在風速", "pt": "Velocidade potencial máx. do vento", "it": "Velocità potenziale max del vento", "ru": "Макс. потенциальная скорость ветра", "ko": "최대 잠재 풍속"},
	"投资方案期望值": {"en": "Investment Plan EV", "fr": "Espérance du plan d'investissement", "de": "Erwartungswert des Investitionsplans", "es": "VE del plan de inversión", "ja": "投資案期待値", "pt": "VE do plano de investimento", "it": "VE del piano di investimento", "ru": "МО плана инвестиций", "ko": "투자안 기댓값"},
	"观望方案期望值": {"en": "Wait-and-See EV", "fr": "Espérance attentiste", "de": "Erwartungswert der Abwartestrategie", "es": "VE expectante", "ja": "静観案期待値", "pt": "VE expectante", "it": "VE attendista", "ru": "МО выжидательной стратегии", "ko": "관망안 기댓값"},
	"收益率变动": {"en": "Yield Change", "fr": "Variation de rendement", "de": "Renditeänderung", "es": "Cambio de rendimiento", "ja": "利回り変動", "pt": "Variação de rendimento", "it": "Variazione di rendimento", "ru": "Изменение доходности", "ko": "수익률 변동"},
	"精确价格": {"en": "Exact Price", "fr": "Prix exact", "de": "Exakter Preis", "es": "Precio exacto", "ja": "正確価格", "pt": "Preço exato", "it": "Prezzo esatto", "ru": "Точная цена", "ko": "정확 가격"},
	"久期+凸性近似": {"en": "Duration+Convexity Approx.", "fr": "Approx. duration+convexité", "de": "Duration+Konvexität-Näherung", "es": "Aprox. duración+convexidad", "ja": "デュレーション+凸性近似", "pt": "Aprox. duração+convexidade", "it": "Appross. duration+convessità", "ru": "Прибл. дюрация+выпуклость", "ko": "듀레이션+볼록성 근사"},
	"电极": {"en": "Electrode", "fr": "Électrode", "de": "Elektrode", "es": "Electrodo", "ja": "電極", "pt": "Eletrodo", "it": "Elettrodo", "ru": "Электрод", "ko": "전극"},
	"三角形": {"en": "Triangle", "fr": "Triangle", "de": "Dreieck", "es": "Triángulo", "ja": "三角形", "pt": "Triângulo", "it": "Triangolo", "ru": "Треугольник", "ko": "삼각형"},
	"双方": {"en": "Both", "fr": "Les deux", "de": "Beide", "es": "Ambos", "ja": "両者", "pt": "Ambos", "it": "Entrambi", "ru": "Оба", "ko": "양쪽"},
	"极点": {"en": "Pole", "fr": "Pôle", "de": "Pol", "es": "Polo", "ja": "極", "pt": "Polo", "it": "Polo", "ru": "Полюс", "ko": "극점"},
	"匝比": {"en": "Turns Ratio", "fr": "Rapport de spires", "de": "Windungsverhältnis", "es": "Relación de espiras", "ja": "巻数比", "pt": "Razão de espiras", "it": "Rapporto di spire", "ru": "Коэфф. трансформации", "ko": "권수비"},
	"总供给量": {"en": "Total Supply", "fr": "Offre totale", "de": "Gesamtangebot", "es": "Oferta total", "ja": "総供給量", "pt": "Oferta total", "it": "Offerta totale", "ru": "Общее предложение", "ko": "총 공급량"},
	"储存能量": {"en": "Stored Energy", "fr": "Énergie stockée", "de": "Gespeicherte Energie", "es": "Energía almacenada", "ja": "蓄積エネルギー", "pt": "Energia armazenada", "it": "Energia immagazzinata", "ru": "Запасённая энергия", "ko": "저장 에너지"},
	"时间差": {"en": "Time Difference", "fr": "Écart de temps", "de": "Zeitdifferenz", "es": "Diferencia de tiempo", "ja": "時間差", "pt": "Diferença de tempo", "it": "Differenza di tempo", "ru": "Разница во времени", "ko": "시간차"},
	"释放能量": {"en": "Released Energy", "fr": "Énergie libérée", "de": "Freigesetzte Energie", "es": "Energía liberada", "ja": "放出エネルギー", "pt": "Energia liberada", "it": "Energia rilasciata", "ru": "Выделенная энергия", "ko": "방출 에너지"},
	"回波时间": {"en": "Echo Time", "fr": "Temps d'écho", "de": "Echozeit", "es": "Tiempo de eco", "ja": "エコー時間", "pt": "Tempo de eco", "it": "Tempo di eco", "ru": "Время эха", "ko": "반향 시간"},
	"介质": {"en": "Medium", "fr": "Milieu", "de": "Medium", "es": "Medio", "ja": "媒質", "pt": "Meio", "it": "Mezzo", "ru": "Среда", "ko": "매질"},
	"年龄": {"en": "Age", "fr": "Âge", "de": "Alter", "es": "Edad", "ja": "年齢", "pt": "Idade", "it": "Età", "ru": "Возраст", "ko": "나이"},
	"值": {"en": "Value", "fr": "Valeur", "de": "Wert", "es": "Valor", "ja": "値", "pt": "Valor", "it": "Valore", "ru": "Значение", "ko": "값"},
	"降雨量": {"en": "Rainfall", "fr": "Précipitations", "de": "Niederschlag", "es": "Precipitación", "ja": "降水量", "pt": "Precipitação", "it": "Precipitazione", "ru": "Осадки", "ko": "강우량"},
	"补给量": {"en": "Recharge", "fr": "Recharge", "de": "Neubildung", "es": "Recarga", "ja": "涵養量", "pt": "Recarga", "it": "Ricarica", "ru": "Подпитка", "ko": "함양량"},
	"成交价": {"en": "Deal Price", "fr": "Prix de transaction", "de": "Abschlusspreis", "es": "Precio de cierre", "ja": "約定価格", "pt": "Preço de fechamento", "it": "Prezzo di chiusura", "ru": "Цена сделки", "ko": "체결가"},
	"先验": {"en": "Prior", "fr": "A priori", "de": "A-priori", "es": "A priori", "ja": "事前", "pt": "A priori", "it": "A priori", "ru": "Априорный", "ko": "사전"},
	"后验": {"en": "Posterior", "fr": "A posteriori", "de": "A-posteriori", "es": "A posteriori", "ja": "事後", "pt": "A posteriori", "it": "A posteriori", "ru": "Апостериорный", "ko": "사후"},
	"弯曲": {"en": "Bending", "fr": "Flexion", "de": "Biegung", "es": "Flexión", "ja": "曲げ", "pt": "Flexão", "it": "Flessione", "ru": "Изгиб", "ko": "굽힘"},
	"次数": {"en": "Count", "fr": "Nombre", "de": "Anzahl", "es": "Número", "ja": "回数", "pt": "Número", "it": "Numero", "ru": "Число", "ko": "횟수"},
	"看涨期权": {"en": "Call Option", "fr": "Option d'achat", "de": "Kaufoption", "es": "Opción de compra", "ja": "コールオプション", "pt": "Opção de compra", "it": "Opzione call", "ru": "Опцион колл", "ko": "콜옵션"},
	"到期": {"en": "Maturity", "fr": "Échéance", "de": "Fälligkeit", "es": "Vencimiento", "ja": "満期", "pt": "Vencimento", "it": "Scadenza", "ru": "Погашение", "ko": "만기"},
	"排队": {"en": "Queue", "fr": "File", "de": "Warteschlange", "es": "Cola", "ja": "待ち行列", "pt": "Fila", "it": "Coda", "ru": "Очередь", "ko": "대기행렬"},
	"百": {"en": "100", "fr": "100", "de": "100", "es": "100", "ja": "百", "pt": "100", "it": "100", "ru": "100", "ko": "백"},
	"行程时间": {"en": "Travel Time", "fr": "Temps de parcours", "de": "Reisezeit", "es": "Tiempo de viaje", "ja": "所要時間", "pt": "Tempo de viagem", "it": "Tempo di viaggio", "ru": "Время в пути", "ko": "통행 시간"},
	"无新路时行程时间": {"en": "Travel Time without New Road", "fr": "Temps sans nouvelle route", "de": "Reisezeit ohne neue Straße", "es": "Tiempo sin nueva vía", "ja": "新路なし所要時間", "pt": "Tempo sem nova via", "it": "Tempo senza nuova strada", "ru": "Время без новой дороги", "ko": "신설 도로 없을 때 통행시간"},
	"加新路后行程时间": {"en": "Travel Time with New Road", "fr": "Temps avec nouvelle route", "de": "Reisezeit mit neuer Straße", "es": "Tiempo con nueva vía", "ja": "新路あり所要時間", "pt": "Tempo com nova via", "it": "Tempo con nuova strada", "ru": "Время с новой дорогой", "ko": "신설 도로 후 통행시간"},
	"国内外": {"en": "Domestic vs Foreign", "fr": "National vs étranger", "de": "Inland vs Ausland", "es": "Nacional vs extranjero", "ja": "国内外", "pt": "Nacional vs estrangeiro", "it": "Nazionale vs estero", "ru": "Внутренний и внешний", "ko": "국내외"},
	"折射率": {"en": "Refractive Index", "fr": "Indice de réfraction", "de": "Brechungsindex", "es": "Índice de refracción", "ja": "屈折率", "pt": "Índice de refração", "it": "Indice di rifrazione", "ru": "Показатель преломления", "ko": "굴절률"},
	"共轭碱/酸比": {"en": "Conjugate Base/Acid Ratio", "fr": "Rapport base/acide conjugués", "de": "Konjugiertes Base-Säure-Verhältnis", "es": "Relación base/ácido conjugados", "ja": "共役塩基/酸比", "pt": "Razão base/ácido conjugados", "it": "Rapporto base/acido coniugati", "ru": "Отношение сопряжённых оснований и кислот", "ko": "공액 염기/산 비"},
	"端部": {"en": "End", "fr": "Extrémité", "de": "Ende", "es": "Extremo", "ja": "端部", "pt": "Extremidade", "it": "Estremità", "ru": "Конец", "ko": "단부"},
	"储存": {"en": "Stored", "fr": "Stocké", "de": "Gespeichert", "es": "Almacenado", "ja": "蓄積", "pt": "Armazenado", "it": "Immagazzinato", "ru": "Запасённый", "ko": "저장"},
	"释放": {"en": "Released", "fr": "Libéré", "de": "Freigesetzt", "es": "Liberado", "ja": "放出", "pt": "Liberado", "it": "Rilasciato", "ru": "Выделенный", "ko": "방출"},
	"成功次数": {"en": "Success Count", "fr": "Nombre de succès", "de": "Erfolgsanzahl", "es": "Número de éxitos", "ja": "成功回数", "pt": "Número de sucessos", "it": "Numero di successi", "ru": "Число успехов", "ko": "성공 횟수"},
	"排队长度": {"en": "Queue Length", "fr": "Longueur de file", "de": "Warteschlangenlänge", "es": "Longitud de cola", "ja": "待ち行列長", "pt": "Comprimento da fila", "it": "Lunghezza della coda", "ru": "Длина очереди", "ko": "대기행렬 길이"},
	"数据": {"en": "Data", "fr": "Données", "de": "Daten", "es": "Datos", "ja": "データ", "pt": "Dados", "it": "Dati", "ru": "Данные", "ko": "데이터"},
	"数": {"en": "n", "fr": "n", "de": "n", "es": "n", "ja": "数", "pt": "n", "it": "n", "ru": "n", "ko": "n"},
	"等效应力": {"en": "Equivalent Stress", "fr": "Contrainte équivalente", "de": "Vergleichsspannung", "es": "Tensión equivalente", "ja": "相当応力", "pt": "Tensão equivalente", "it": "Tensione equivalente", "ru": "Эквивалентное напряжение", "ko": "등가 응력"},
	"命中率": {"en": "Hit Rate", "fr": "Taux de réussite", "de": "Trefferquote", "es": "Tasa de acierto", "ja": "命中率", "pt": "Taxa de acerto", "it": "Tasso di successo", "ru": "Доля попаданий", "ko": "적중률"},
	"坡度": {"en": "Slope Gradient", "fr": "Pente", "de": "Gefälle", "es": "Pendiente", "ja": "勾配", "pt": "Declividade", "it": "Pendenza", "ru": "Уклон", "ko": "경사"},
	"侵蚀": {"en": "Erosion", "fr": "Érosion", "de": "Erosion", "es": "Erosión", "ja": "侵食", "pt": "Erosão", "it": "Erosione", "ru": "Эрозия", "ko": "침식"},
	"资本": {"en": "Capital", "fr": "Capital", "de": "Kapital", "es": "Capital", "ja": "資本", "pt": "Capital", "it": "Capitale", "ru": "Капитал", "ko": "자본"},
	"溶解度": {"en": "Solubility", "fr": "Solubilité", "de": "Löslichkeit", "es": "Solubilidad", "ja": "溶解度", "pt": "Solubilidade", "it": "Solubilità", "ru": "Растворимость", "ko": "용해도"},
	"裕度": {"en": "Margin", "fr": "Marge", "de": "Reserve", "es": "Margen", "ja": "余裕", "pt": "Margem", "it": "Margine", "ru": "Запас", "ko": "여유"},
	"背叛": {"en": "Defection", "fr": "Trahison", "de": "Verrat", "es": "Deserción", "ja": "裏切り", "pt": "Deserção", "it": "Defezione", "ru": "Предательство", "ko": "배신"},
	"差距": {"en": "Gap", "fr": "Écart", "de": "Gefälle", "es": "Brecha", "ja": "格差", "pt": "Diferença", "it": "Divario", "ru": "Разрыв", "ko": "격차"},
	"系统": {"en": "System", "fr": "Système", "de": "System", "es": "Sistema", "ja": "システム", "pt": "Sistema", "it": "Sistema", "ru": "Система", "ko": "시스템"},
	"刺激": {"en": "Stimulus", "fr": "Stimulus", "de": "Reiz", "es": "Estímulo", "ja": "刺激", "pt": "Estímulo", "it": "Stimolo", "ru": "Стимул", "ko": "자극"},
	"干扰程度": {"en": "Interference Level", "fr": "Niveau d'interférence", "de": "Interferenzgrad", "es": "Nivel de interferencia", "ja": "干渉度", "pt": "Nível de interferência", "it": "Livello di interferenza", "ru": "Степень помех", "ko": "간섭 정도"},
	"扭转角": {"en": "Torsion Angle", "fr": "Angle de torsion", "de": "Torsionswinkel", "es": "Ángulo de torsión", "ja": "ねじれ角", "pt": "Ângulo de torção", "it": "Angolo di torsione", "ru": "Угол кручения", "ko": "비틀림 각"},
	"信任度": {"en": "Trust Level", "fr": "Niveau de confiance", "de": "Vertrauensniveau", "es": "Nivel de confianza", "ja": "信頼度", "pt": "Nível de confiança", "it": "Livello di fiducia", "ru": "Уровень доверия", "ko": "신뢰도"},
	"投资者": {"en": "Investor", "fr": "Investisseur", "de": "Investor", "es": "Inversor", "ja": "投資家", "pt": "Investidor", "it": "Investitore", "ru": "Инвестор", "ko": "투자자"},
	"受托者": {"en": "Trustee", "fr": "Mandataire", "de": "Treuhänder", "es": "Fideicomisario", "ja": "受託者", "pt": "Fiduciário", "it": "Fiduciario", "ru": "Доверенное лицо", "ko": "수탁자"},
	"接受": {"en": "Acceptance", "fr": "Acceptation", "de": "Akzeptanz", "es": "Aceptación", "ja": "受容", "pt": "Aceitação", "it": "Accettazione", "ru": "Принятие", "ko": "수용"},
	"第二主应力": {"en": "Second Principal Stress", "fr": "Deuxième contrainte principale", "de": "Zweite Hauptspannung", "es": "Segunda tensión principal", "ja": "第二主応力", "pt": "Segunda tensão principal", "it": "Seconda tensione principale", "ru": "Второе главное напряжение", "ko": "제2 주응력"},
	"屈服强度线": {"en": "Yield Strength Line", "fr": "Ligne de limite élastique", "de": "Streckgrenzenlinie", "es": "Línea de límite elástico", "ja": "降伏強度線", "pt": "Linha de escoamento", "it": "Linea di snervamento", "ru": "Линия предела текучести", "ko": "항복강도선"},
	"准确率": {"en": "Accuracy", "fr": "Précision", "de": "Genauigkeit", "es": "Precisión", "ja": "正確率", "pt": "Precisão", "it": "Accuratezza", "ru": "Точность", "ko": "정확률"},
	"海外": {"en": "Overseas", "fr": "À l'étranger", "de": "Übersee", "es": "En el extranjero", "ja": "海外", "pt": "No exterior", "it": "All'estero", "ru": "За рубежом", "ko": "해외"},
	"析出": {"en": "Precipitated", "fr": "Précipité", "de": "Ausgeschieden", "es": "Precipitado", "ja": "析出", "pt": "Precipitado", "it": "Precipitato", "ru": "Выпавший", "ko": "석출"},
	"熵变": {"en": "Entropy Change", "fr": "Variation d'entropie", "de": "Entropieänderung", "es": "Cambio de entropía", "ja": "エントロピー変化", "pt": "Variação de entropia", "it": "Variazione di entropia", "ru": "Изменение энтропии", "ko": "엔트로피 변화"},
	"无差异组合": {"en": "Indifference Bundle", "fr": "Panier d'indifférence", "de": "Indifferenzbündel", "es": "Cesta de indiferencia", "ja": "無差別組合せ", "pt": "Cesta de indiferença", "it": "Paniere di indifferenza", "ru": "Набор безразличия", "ko": "무차별 묶음"},
	"行星": {"en": "Planet", "fr": "Planète", "de": "Planet", "es": "Planeta", "ja": "惑星", "pt": "Planeta", "it": "Pianeta", "ru": "Планета", "ko": "행성"},
	"木星": {"en": "Jupiter", "fr": "Jupiter", "de": "Jupiter", "es": "Júpiter", "ja": "木星", "pt": "Júpiter", "it": "Giove", "ru": "Юпитер", "ko": "목성"},
	"合作": {"en": "Cooperation", "fr": "Coopération", "de": "Kooperation", "es": "Cooperación", "ja": "協力", "pt": "Cooperação", "it": "Cooperazione", "ru": "Кооперация", "ko": "협력"},
	"接受阈值": {"en": "Acceptance Threshold", "fr": "Seuil d'acceptation", "de": "Akzeptanzschwelle", "es": "Umbral de aceptación", "ja": "受容閾値", "pt": "Limiar de aceitação", "it": "Soglia di accettazione", "ru": "Порог принятия", "ko": "수용 임계값"},
	"置信": {"en": "Confidence", "fr": "Confiance", "de": "Konfidenz", "es": "Confianza", "ja": "信頼", "pt": "Confiança", "it": "Confidenza", "ru": "Доверие", "ko": "신뢰"},
	"占据": {"en": "Occupancy", "fr": "Occupation", "de": "Besetzung", "es": "Ocupación", "ja": "占有", "pt": "Ocupação", "it": "Occupazione", "ru": "Заселённость", "ko": "점유"},
	"临界": {"en": "Critical", "fr": "Critique", "de": "Kritisch", "es": "Crítico", "ja": "臨界", "pt": "Crítico", "it": "Critico", "ru": "Критический", "ko": "임계"},
	"碱": {"en": "Base", "fr": "Base", "de": "Base", "es": "Base", "ja": "塩基", "pt": "Base", "it": "Base", "ru": "Основание", "ko": "염기"},
	"酸": {"en": "Acid", "fr": "Acide", "de": "Säure", "es": "Ácido", "ja": "酸", "pt": "Ácido", "it": "Acido", "ru": "Кислота", "ko": "산"},
	"介数中心性": {"en": "Betweenness Centrality", "fr": "Centralité d'intermédiarité", "de": "Betweenness-Zentralität", "es": "Centralidad de intermediación", "ja": "媒介中心性", "pt": "Centralidade de intermediação", "it": "Centralità di intermediazione", "ru": "Центральность по посредничеству", "ko": "매개 중심성"},
	"撞车": {"en": "Collision", "fr": "Collision", "de": "Zusammenstoß", "es": "Colisión", "ja": "衝突", "pt": "Colisão", "it": "Collisione", "ru": "Столкновение", "ko": "충돌"},
	"项目": {"en": "Project", "fr": "Projet", "de": "Projekt", "es": "Proyecto", "ja": "プロジェクト", "pt": "Projeto", "it": "Progetto", "ru": "Проект", "ko": "프로젝트"},
	"声源": {"en": "Sound Source", "fr": "Source sonore", "de": "Schallquelle", "es": "Fuente sonora", "ja": "音源", "pt": "Fonte sonora", "it": "Sorgente sonora", "ru": "Источник звука", "ko": "음원"},
	"主观": {"en": "Subjective", "fr": "Subjectif", "de": "Subjektiv", "es": "Subjetivo", "ja": "主観", "pt": "Subjetivo", "it": "Soggettivo", "ru": "Субъективный", "ko": "주관적"},
	"采纳者": {"en": "Adopter", "fr": "Adoptant", "de": "Adoptierer", "es": "Adoptante", "ja": "採用者", "pt": "Adotante", "it": "Adottante", "ru": "Принявший", "ko": "채택자"},
	"贪心": {"en": "Greedy", "fr": "Glouton", "de": "Gierig", "es": "Codicioso", "ja": "貪欲", "pt": "Guloso", "it": "Avido", "ru": "Жадный", "ko": "탐욕적"},
	"直线": {"en": "Line", "fr": "Ligne", "de": "Gerade", "es": "Recta", "ja": "直線", "pt": "Reta", "it": "Retta", "ru": "Прямая", "ko": "직선"},
	"坡度因子": {"en": "Slope Factor", "fr": "Facteur de pente", "de": "Hangfaktor", "es": "Factor de pendiente", "ja": "傾斜因子", "pt": "Fator de declive", "it": "Fattore di pendenza", "ru": "Фактор уклона", "ko": "경사 인자"},
	"侵蚀速率": {"en": "Erosion Rate", "fr": "Taux d'érosion", "de": "Erosionsrate", "es": "Tasa de erosión", "ja": "侵食速度", "pt": "Taxa de erosão", "it": "Tasso di erosione", "ru": "Скорость эрозии", "ko": "침식 속도"},
	"人均资本": {"en": "Per-Capita Capital", "fr": "Capital par habitant", "de": "Pro-Kopf-Kapital", "es": "Capital per cápita", "ja": "一人当たり資本", "pt": "Capital per capita", "it": "Capitale pro capite", "ru": "Капитал на душу", "ko": "1인당 자본"},
	"人均产出": {"en": "Per-Capita Output", "fr": "Production par habitant", "de": "Pro-Kopf-Produktion", "es": "Producción per cápita", "ja": "一人当たり産出", "pt": "Produção per capita", "it": "Produzione pro capite", "ru": "Выпуск на душу", "ko": "1인당 산출"},
	"目标距离": {"en": "Target Distance", "fr": "Distance cible", "de": "Zielentfernung", "es": "Distancia objetivo", "ja": "目標距離", "pt": "Distância alvo", "it": "Distanza target", "ru": "Целевая дистанция", "ko": "목표 거리"},
	"相位裕度": {"en": "Phase Margin", "fr": "Marge de phase", "de": "Phasenreserve", "es": "Margen de fase", "ja": "位相余裕", "pt": "Margem de fase", "it": "Margine di fase", "ru": "Запас по фазе", "ko": "위상 여유"},
	"风险参数": {"en": "Risk Parameter", "fr": "Paramètre de risque", "de": "Risikoparameter", "es": "Parámetro de riesgo", "ja": "リスクパラメータ", "pt": "Parâmetro de risco", "it": "Parametro di rischio", "ru": "Параметр риска", "ko": "위험 파라미터"},
	"背叛收益": {"en": "Defection Payoff", "fr": "Gain de trahison", "de": "Verrat-Auszahlung", "es": "Pago por deserción", "ja": "裏切り利得", "pt": "Ganho de deserção", "it": "Payoff di defezione", "ru": "Выигрыш при предательстве", "ko": "배신 보수"},
	"刺激强度": {"en": "Stimulus Intensity", "fr": "Intensité du stimulus", "de": "Reizintensität", "es": "Intensidad del estímulo", "ja": "刺激強度", "pt": "Intensidade do estímulo", "it": "Intensità dello stimolo", "ru": "Интенсивность стимула", "ko": "자극 강도"},
	"投资者净收益": {"en": "Investor Net Gain", "fr": "Gain net de l'investisseur", "de": "Nettoertrag des Investors", "es": "Ganancia neta del inversor", "ja": "投資家純利得", "pt": "Ganho líquido do investidor", "it": "Guadagno netto dell'investitore", "ru": "Чистый выигрыш инвестора", "ko": "투자자 순이익"},
	"受托者收益": {"en": "Trustee Gain", "fr": "Gain du mandataire", "de": "Gewinn des Treuhänders", "es": "Ganancia del fideicomisario", "ja": "受託者利得", "pt": "Ganho do fiduciário", "it": "Guadagno del fiduciario", "ru": "Выигрыш доверенного лица", "ko": "수탁자 이익"},
	"回忆准确率": {"en": "Recall Accuracy", "fr": "Précision de rappel", "de": "Erinnerungsgenauigkeit", "es": "Precisión de recuerdo", "ja": "再生正確率", "pt": "Precisão de recordação", "it": "Accuratezza di rievocazione", "ru": "Точность воспроизведения", "ko": "회상 정확률"},
	"析出质量": {"en": "Precipitated Mass", "fr": "Masse précipitée", "de": "Ausgeschiedene Masse", "es": "Masa precipitada", "ja": "析出質量", "pt": "Massa precipitada", "it": "Massa precipitata", "ru": "Масса осадка", "ko": "석출 질량"},
	"行星质量": {"en": "Planet Mass", "fr": "Masse planétaire", "de": "Planetenmasse", "es": "Masa planetaria", "ja": "惑星質量", "pt": "Massa planetária", "it": "Massa planetaria", "ru": "Масса планеты", "ko": "행성 질량"},
	"合作水平": {"en": "Cooperation Level", "fr": "Niveau de coopération", "de": "Kooperationsniveau", "es": "Nivel de cooperación", "ja": "協力水準", "pt": "Nível de cooperação", "it": "Livello di cooperazione", "ru": "Уровень кооперации", "ko": "협력 수준"},
	"置信水平": {"en": "Confidence Level", "fr": "Niveau de confiance", "de": "Konfidenzniveau", "es": "Nivel de confianza", "ja": "信頼水準", "pt": "Nível de confiança", "it": "Livello di confidenza", "ru": "Уровень доверия", "ko": "신뢰 수준"},
	"平均占据数": {"en": "Mean Occupancy", "fr": "Occupation moyenne", "de": "Mittlere Besetzung", "es": "Ocupación media", "ja": "平均占有数", "pt": "Ocupação média", "it": "Occupazione media", "ru": "Средняя заселённость", "ko": "평균 점유 수"},
	"临界载荷": {"en": "Critical Load", "fr": "Charge critique", "de": "Kritische Last", "es": "Carga crítica", "ja": "臨界荷重", "pt": "Carga crítica", "it": "Carico critico", "ru": "Критическая нагрузка", "ko": "임계 하중"},
	"平均项目工期": {"en": "Mean Project Duration", "fr": "Durée moyenne de projet", "de": "Mittlere Projektdauer", "es": "Duración media del proyecto", "ja": "平均工期", "pt": "Duração média do projeto", "it": "Durata media del progetto", "ru": "Средняя длительность проекта", "ko": "평균 공기"},
	"声源数": {"en": "Source Count", "fr": "Nombre de sources", "de": "Quellenzahl", "es": "Número de fuentes", "ja": "音源数", "pt": "Número de fontes", "it": "Numero di sorgenti", "ru": "Число источников", "ko": "음원 수"},
	"主观价值": {"en": "Subjective Value", "fr": "Valeur subjective", "de": "Subjektiver Wert", "es": "Valor subjetivo", "ja": "主観的価値", "pt": "Valor subjetivo", "it": "Valore soggettivo", "ru": "Субъективная ценность", "ko": "주관적 가치"},
	"累计采纳者": {"en": "Cumulative Adopters", "fr": "Adoptants cumulés", "de": "Kumulierte Adoptierer", "es": "Adoptantes acumulados", "ja": "累積採用者", "pt": "Adotantes acumulados", "it": "Adottanti cumulativi", "ru": "Накопленные принявшие", "ko": "누적 채택자"},
	"贪心价值": {"en": "Greedy Value", "fr": "Valeur gloutonne", "de": "Gieriger Wert", "es": "Valor codicioso", "ja": "貪欲価値", "pt": "Valor guloso", "it": "Valore avido", "ru": "Жадное значение", "ko": "탐욕 값"},
	"真实直线": {"en": "True Line", "fr": "Droite réelle", "de": "Wahre Gerade", "es": "Recta real", "ja": "真の直線", "pt": "Reta real", "it": "Retta reale", "ru": "Истинная прямая", "ko": "실제 직선"},
	"光强": {"en": "Light Intensity", "fr": "Intensité lumineuse", "de": "Lichtintensität", "es": "Intensidad luminosa", "ja": "光強度", "pt": "Intensidade luminosa", "it": "Intensità luminosa", "ru": "Сила света", "ko": "광도"},
	"测量夹角": {"en": "Measured Angle", "fr": "Angle mesuré", "de": "Messwinkel", "es": "Ángulo medido", "ja": "測定角", "pt": "Ângulo medido", "it": "Angolo misurato", "ru": "Измеренный угол", "ko": "측정 각도"},
	"距前缘": {"en": "From Leading Edge", "fr": "Depuis le bord d'attaque", "de": "Von der Vorderkante", "es": "Desde el borde de ataque", "ja": "前縁から", "pt": "Da borda de ataque", "it": "Dal bordo d'attacco", "ru": "От передней кромки", "ko": "앞전에서"},
	"高技能移民率": {"en": "Skilled Migration Rate", "fr": "Taux de migration qualifiée", "de": "Fachkräftemigrationsrate", "es": "Tasa de migración cualificada", "ja": "高度人材移住率", "pt": "Taxa de migração qualificada", "it": "Tasso di migrazione qualificata", "ru": "Доля квалифицированной миграции", "ko": "고숙련 이주율"},
	"贝塔系数": {"en": "Beta Coefficient", "fr": "Coefficient bêta", "de": "Beta-Koeffizient", "es": "Coeficiente beta", "ja": "ベータ係数", "pt": "Coeficiente beta", "it": "Coefficiente beta", "ru": "Коэффициент бета", "ko": "베타 계수"},
	"示弱": {"en": "Swerve", "fr": "Céder", "de": "Ausweichen", "es": "Ceder", "ja": "回避", "pt": "Ceder", "it": "Cedere", "ru": "Уступка", "ko": "회피"},
	"双方示弱": {"en": "Both Swerve", "fr": "Les deux cèdent", "de": "Beide weichen aus", "es": "Ambos ceden", "ja": "両者回避", "pt": "Ambos cedem", "it": "Entrambi cedono", "ru": "Оба уступают", "ko": "양쪽 회피"},
	"单方强硬": {"en": "One Tough", "fr": "Un seul dur", "de": "Einer hart", "es": "Uno duro", "ja": "片方強硬", "pt": "Um duro", "it": "Uno duro", "ru": "Один жёсткий", "ko": "한쪽 강경"},
	"模块度": {"en": "Modularity", "fr": "Modularité", "de": "Modularität", "es": "Modularidad", "ja": "モジュラリティ", "pt": "Modularidade", "it": "Modularità", "ru": "Модулярность", "ko": "모듈성"},
	"退行速度": {"en": "Recession Velocity", "fr": "Vitesse de récession", "de": "Rezessionsgeschwindigkeit", "es": "Velocidad de recesión", "ja": "後退速度", "pt": "Velocidade de recessão", "it": "Velocità di recessione", "ru": "Скорость удаления", "ko": "후퇴 속도"},
	"违约概率": {"en": "Default Probability", "fr": "Probabilité de défaut", "de": "Ausfallwahrscheinlichkeit", "es": "Probabilidad de incumplimiento", "ja": "デフォルト確率", "pt": "Probabilidade de inadimplência", "it": "Probabilità di default", "ru": "Вероятность дефолта", "ko": "부도 확률"},
	"惩罚严厉度": {"en": "Punishment Severity", "fr": "Sévérité de la punition", "de": "Strafhärte", "es": "Severidad del castigo", "ja": "罰の厳しさ", "pt": "Severidade da punição", "it": "Severità della punizione", "ru": "Строгость наказания", "ko": "처벌 엄격도"},
	"犯罪率": {"en": "Crime Rate", "fr": "Taux de criminalité", "de": "Kriminalitätsrate", "es": "Tasa de criminalidad", "ja": "犯罪率", "pt": "Taxa de criminalidade", "it": "Tasso di criminalità", "ru": "Уровень преступности", "ko": "범죄율"},
	"临界角": {"en": "Critical Angle", "fr": "Angle critique", "de": "Grenzwinkel", "es": "Ángulo crítico", "ja": "臨界角", "pt": "Ângulo crítico", "it": "Angolo critico", "ru": "Критический угол", "ko": "임계각"},
	"利他系数": {"en": "Altruism Coeff.", "fr": "Coefficient d'altruisme", "de": "Altruismuskoeffizient", "es": "Coef. de altruismo", "ja": "利他係数", "pt": "Coef. de altruísmo", "it": "Coeff. di altruismo", "ru": "Коэфф. альтруизма", "ko": "이타 계수"},
	"互联网普及率": {"en": "Internet Penetration", "fr": "Pénétration d'Internet", "de": "Internetverbreitung", "es": "Penetración de Internet", "ja": "インターネット普及率", "pt": "Penetração da Internet", "it": "Penetrazione di Internet", "ru": "Проникновение интернета", "ko": "인터넷 보급률"},
	"记忆保持率": {"en": "Memory Retention", "fr": "Rétention mnésique", "de": "Gedächtnisretention", "es": "Retención de memoria", "ja": "記憶保持率", "pt": "Retenção de memória", "it": "Ritenzione mnestica", "ru": "Сохранение в памяти", "ko": "기억 유지율"},
	"巨连通分量占比": {"en": "Giant Component Share", "fr": "Part de la composante géante", "de": "Anteil der Riesenkomponente", "es": "Proporción de componente gigante", "ja": "巨大成分割合", "pt": "Participação do componente gigante", "it": "Quota della componente gigante", "ru": "Доля гигантской компоненты", "ko": "거대 연결요소 비중"},
	"透过率": {"en": "Transmittance", "fr": "Transmittance", "de": "Transmissionsgrad", "es": "Transmitancia", "ja": "透過率", "pt": "Transmitância", "it": "Trasmittanza", "ru": "Коэфф. пропускания", "ko": "투과율"},
	"植物": {"en": "Plants", "fr": "Plantes", "de": "Pflanzen", "es": "Plantas", "ja": "植物", "pt": "Plantas", "it": "Piante", "ru": "Растения", "ko": "식물"},
	"均方误差": {"en": "Mean Squared Error", "fr": "Erreur quadratique moyenne", "de": "Mittlerer quadratischer Fehler", "es": "Error cuadrático medio", "ja": "平均二乗誤差", "pt": "Erro quadrático médio", "it": "Errore quadratico medio", "ru": "Среднеквадратичная ошибка", "ko": "평균 제곱 오차"},
	"深度": {"en": "Depth", "fr": "Profondeur", "de": "Tiefe", "es": "Profundidad", "ja": "深さ", "pt": "Profundidade", "it": "Profondità", "ru": "Глубина", "ko": "깊이"},
	"两地距离": {"en": "Two-Point Distance", "fr": "Distance entre deux points", "de": "Entfernung zweier Punkte", "es": "Distancia entre dos puntos", "ja": "二点間距離", "pt": "Distância entre pontos", "it": "Distanza tra due punti", "ru": "Расстояние между точками", "ko": "두 지점 거리"},
	"距抽水井距离": {"en": "From Pumping Well", "fr": "Depuis le puits de pompage", "de": "Vom Förderbrunnen", "es": "Desde el pozo de bombeo", "ja": "揚水井から", "pt": "Do poço de bombeamento", "it": "Dal pozzo di pompaggio", "ru": "От скважины", "ko": "양수정에서"},
	"震级": {"en": "Magnitude", "fr": "Magnitude", "de": "Magnitude", "es": "Magnitud", "ja": "マグニチュード", "pt": "Magnitude", "it": "Magnitudo", "ru": "Магнитуда", "ko": "규모"},
	"对数频度": {"en": "Log Frequency", "fr": "Fréquence logarithmique", "de": "Logarithmische Häufigkeit", "es": "Frecuencia logarítmica", "ja": "対数頻度", "pt": "Frequência logarítmica", "it": "Frequenza logaritmica", "ru": "Логарифмическая частота", "ko": "로그 빈도"},
	"恒星光度": {"en": "Stellar Luminosity", "fr": "Luminosité stellaire", "de": "Sternleuchtkraft", "es": "Luminosidad estelar", "ja": "恒星光度", "pt": "Luminosidade estelar", "it": "Luminosità stellare", "ru": "Светимость звезды", "ko": "항성 광도"},
	"内缘": {"en": "Inner Edge", "fr": "Bord interne", "de": "Innenkante", "es": "Borde interior", "ja": "内縁", "pt": "Borda interna", "it": "Bordo interno", "ru": "Внутренняя граница", "ko": "내부 경계"},
	"外缘": {"en": "Outer Edge", "fr": "Bord externe", "de": "Außenkante", "es": "Borde exterior", "ja": "外縁", "pt": "Borda externa", "it": "Bordo esterno", "ru": "Внешняя граница", "ko": "외부 경계"},
	"能级": {"en": "Energy Level", "fr": "Niveau d'énergie", "de": "Energieniveau", "es": "Nivel de energía", "ja": "エネルギー準位", "pt": "Nível de energia", "it": "Livello energetico", "ru": "Энергетический уровень", "ko": "에너지 준위"},
	"颈口面积": {"en": "Neck Area", "fr": "Section du col", "de": "Halsfläche", "es": "Área del cuello", "ja": "ネック面積", "pt": "Área do gargalo", "it": "Area del collo", "ru": "Площадь горлышка", "ko": "목 면적"},
	"目标轨道高度": {"en": "Target Orbit Altitude", "fr": "Altitude orbitale cible", "de": "Zielbahnhöhe", "es": "Altitud orbital objetivo", "ja": "目標軌道高度", "pt": "Altitude orbital alvo", "it": "Altitudine orbitale target", "ru": "Целевая высота орбиты", "ko": "목표 궤도 고도"},
	"城市化率": {"en": "Urbanization Rate", "fr": "Taux d'urbanisation", "de": "Urbanisierungsrate", "es": "Tasa de urbanización", "ja": "都市化率", "pt": "Taxa de urbanização", "it": "Tasso di urbanizzazione", "ru": "Уровень урбанизации", "ko": "도시화율"},
	"光度": {"en": "Luminosity", "fr": "Luminosité", "de": "Leuchtkraft", "es": "Luminosidad", "ja": "光度", "pt": "Luminosidade", "it": "Luminosità", "ru": "Светимость", "ko": "광도"},
	"浮动利率": {"en": "Floating Rate", "fr": "Taux variable", "de": "Variabler Zins", "es": "Tasa flotante", "ja": "変動金利", "pt": "Taxa flutuante", "it": "Tasso variabile", "ru": "Плавающая ставка", "ko": "변동금리"},
	"岛屿面积": {"en": "Island Area", "fr": "Superficie insulaire", "de": "Inselfläche", "es": "Superficie insular", "ja": "島嶼面積", "pt": "Área insular", "it": "Area insulare", "ru": "Площадь острова", "ko": "섬 면적"},
	"最大超前相位": {"en": "Max Lead Phase", "fr": "Phase d'avance max", "de": "Max. Vorhaltephase", "es": "Fase de adelanto máx.", "ja": "最大進み位相", "pt": "Fase de avanço máx.", "it": "Fase anticipatrice max", "ru": "Макс. фаза опережения", "ko": "최대 앞섬 위상"},
	"转化率": {"en": "Conversion Rate", "fr": "Taux de conversion", "de": "Umsatzrate", "es": "Tasa de conversión", "ja": "転換率", "pt": "Taxa de conversão", "it": "Tasso di conversione", "ru": "Коэфф. превращения", "ko": "전환율"},
	"剩余本金": {"en": "Remaining Principal", "fr": "Capital restant", "de": "Restkapital", "es": "Capital restante", "ja": "残元本", "pt": "Principal restante", "it": "Capitale residuo", "ru": "Остаток основного долга", "ko": "잔여 원금"},
	"接受赌博比例": {"en": "Gamble Acceptance", "fr": "Acceptation du pari", "de": "Wettannahme", "es": "Aceptación de apuesta", "ja": "賭け受容率", "pt": "Aceitação de aposta", "it": "Accettazione della scommessa", "ru": "Доля принятия пари", "ko": "도박 수용 비율"},
	"放大率": {"en": "Magnification", "fr": "Grandissement", "de": "Vergrößerung", "es": "Aumento", "ja": "倍率", "pt": "Ampliação", "it": "Ingrandimento", "ru": "Увеличение", "ko": "배율"},
	"斑块占据率": {"en": "Patch Occupancy", "fr": "Occupation des parcelles", "de": "Fleckbesetzung", "es": "Ocupación de parches", "ja": "パッチ占有率", "pt": "Ocupação de manchas", "it": "Occupazione dei patch", "ru": "Заселённость участков", "ko": "패치 점유율"},
	"底物浓度": {"en": "Substrate Concentration", "fr": "Concentration de substrat", "de": "Substratkonzentration", "es": "Concentración de sustrato", "ja": "基質濃度", "pt": "Concentração de substrato", "it": "Concentrazione di substrato", "ru": "Концентрация субстрата", "ko": "기질 농도"},
	"反应速率": {"en": "Reaction Rate", "fr": "Vitesse de réaction", "de": "Reaktionsgeschwindigkeit", "es": "Velocidad de reacción", "ja": "反応速度", "pt": "Taxa de reação", "it": "Velocità di reazione", "ru": "Скорость реакции", "ko": "반응 속도"},
	"小汽车分担率": {"en": "Car Mode Share", "fr": "Part modale auto", "de": "PKW-Anteil", "es": "Cuota modal del coche", "ja": "自動車分担率", "pt": "Participação modal do carro", "it": "Quota modale auto", "ru": "Доля автомобилей", "ko": "승용차 분담률"},
	"公交分担率": {"en": "Transit Mode Share", "fr": "Part modale TC", "de": "ÖV-Anteil", "es": "Cuota modal del transporte", "ja": "公共交通分担率", "pt": "Participação modal do TC", "it": "Quota modale TPL", "ru": "Доля общественного транспорта", "ko": "대중교통 분담률"},
	"截面角": {"en": "Section Angle", "fr": "Angle de section", "de": "Schnittwinkel", "es": "Ángulo de sección", "ja": "断面角", "pt": "Ângulo de seção", "it": "Angolo di sezione", "ru": "Угол сечения", "ko": "단면각"},
	"勒纳指数": {"en": "Lerner Index", "fr": "Indice de Lerner", "de": "Lerner-Index", "es": "Índice de Lerner", "ja": "ラーナー指数", "pt": "Índice de Lerner", "it": "Indice di Lerner", "ru": "Индекс Лернера", "ko": "러너 지수"},
	"海底深度": {"en": "Seabed Depth", "fr": "Profondeur du fond marin", "de": "Meeresbodentiefe", "es": "Profundidad del lecho marino", "ja": "海底深さ", "pt": "Profundidade do leito marinho", "it": "Profondità del fondale", "ru": "Глубина дна", "ko": "해저 깊이"},
	"观点分歧度": {"en": "Opinion Divergence", "fr": "Divergence d'opinion", "de": "Meinungsdivergenz", "es": "Divergencia de opinión", "ja": "意見の相違度", "pt": "Divergência de opinião", "it": "Divergenza di opinione", "ru": "Расхождение мнений", "ko": "의견 분기"},
	"接收角": {"en": "Acceptance Angle", "fr": "Angle d'acceptation", "de": "Akzeptanzwinkel", "es": "Ángulo de aceptación", "ja": "受光角", "pt": "Ângulo de aceitação", "it": "Angolo di accettazione", "ru": "Угол приёма", "ko": "수광각"},
	"谐波阶": {"en": "Harmonic Order", "fr": "Ordre harmonique", "de": "Harmonische Ordnung", "es": "Orden armónico", "ja": "高調波次数", "pt": "Ordem harmônica", "it": "Ordine armonico", "ru": "Порядок гармоники", "ko": "고조파 차수"},
	"流域面积": {"en": "Watershed Area", "fr": "Surface du bassin", "de": "Einzugsgebietsfläche", "es": "Área de cuenca", "ja": "流域面積", "pt": "Área da bacia", "it": "Area del bacino", "ru": "Площадь водосбора", "ko": "유역 면적"},
	"渗透率": {"en": "Permeability", "fr": "Perméabilité", "de": "Permeabilität", "es": "Permeabilidad", "ja": "浸透率", "pt": "Permeabilidade", "it": "Permeabilità", "ru": "Проницаемость", "ko": "투과율"},
	"双方背叛": {"en": "Both Defect", "fr": "Les deux trahissent", "de": "Beide verraten", "es": "Ambos desertan", "ja": "両者裏切り", "pt": "Ambos desertam", "it": "Entrambi tradiscono", "ru": "Оба предают", "ko": "양쪽 배신"},
	"公共品倍率": {"en": "Public Good Multiplier", "fr": "Multiplicateur du bien public", "de": "Multiplikator öffentlicher Güter", "es": "Multiplicador del bien público", "ja": "公共財倍率", "pt": "Multiplicador do bem público", "it": "Moltiplicatore del bene pubblico", "ru": "Множитель общественного блага", "ko": "공공재 배율"},
	"人均回报": {"en": "Per-Capita Return", "fr": "Rendement par habitant", "de": "Pro-Kopf-Rendite", "es": "Retorno per cápita", "ja": "一人当たり利回り", "pt": "Retorno per capita", "it": "Rendimento pro capite", "ru": "Доход на душу", "ko": "1인당 수익"},
	"收入差距": {"en": "Income Gap", "fr": "Écart de revenu", "de": "Einkommensgefälle", "es": "Brecha de ingresos", "ja": "所得格差", "pt": "Diferença de renda", "it": "Divario di reddito", "ru": "Разрыв доходов", "ko": "소득 격차"},
	"净迁移率": {"en": "Net Migration Rate", "fr": "Taux de migration nette", "de": "Nettomigrationsrate", "es": "Tasa de migración neta", "ja": "純移住率", "pt": "Taxa de migração líquida", "it": "Tasso di migrazione netto", "ru": "Чистая миграция", "ko": "순이동률"},
	"势垒宽度": {"en": "Barrier Width", "fr": "Largeur de barrière", "de": "Barrierenbreite", "es": "Ancho de barrera", "ja": "障壁幅", "pt": "Largura da barreira", "it": "Larghezza della barriera", "ru": "Ширина барьера", "ko": "장벽 폭"},
	"难民流": {"en": "Refugee Flow", "fr": "Flux de réfugiés", "de": "Flüchtlingsstrom", "es": "Flujo de refugiados", "ja": "難民フロー", "pt": "Fluxo de refugiados", "it": "Flusso di rifugiati", "ru": "Поток беженцев", "ko": "난민 흐름"},
	"合作者比例": {"en": "Cooperator Share", "fr": "Part de coopérateurs", "de": "Kooperatorenanteil", "es": "Proporción de cooperadores", "ja": "協力者割合", "pt": "Participação de cooperadores", "it": "Quota di cooperatori", "ru": "Доля кооператоров", "ko": "협력자 비율"},
	"吸声面积": {"en": "Absorption Area", "fr": "Surface d'absorption", "de": "Absorptionsfläche", "es": "Área de absorción", "ja": "吸音面積", "pt": "Área de absorção", "it": "Area di assorbimento", "ru": "Площадь поглощения", "ko": "흡음 면적"},
	"知晓者比例": {"en": "Aware Share", "fr": "Part informée", "de": "Anteil der Wissenden", "es": "Proporción informada", "ja": "認知者割合", "pt": "Participação ciente", "it": "Quota consapevole", "ru": "Доля осведомлённых", "ko": "인지자 비율"},
	"尺度因子": {"en": "Scale Factor", "fr": "Facteur d'échelle", "de": "Skalenfaktor", "es": "Factor de escala", "ja": "スケール因子", "pt": "Fator de escala", "it": "Fattore di scala", "ru": "Масштабный фактор", "ko": "척도 인자"},
	"输沙率": {"en": "Sediment Discharge", "fr": "Débit solide", "de": "Geschiebetransport", "es": "Descarga de sedimentos", "ja": "流砂量", "pt": "Descarga de sedimentos", "it": "Portata solida", "ru": "Расход наносов", "ko": "유사량"},
	"隔离指数": {"en": "Segregation Index", "fr": "Indice de ségrégation", "de": "Segregationsindex", "es": "Índice de segregación", "ja": "分離指数", "pt": "Índice de segregação", "it": "Indice di segregazione", "ru": "Индекс сегрегации", "ko": "분리 지수"},
	"虚报率": {"en": "Overbidding Rate", "fr": "Taux de surenchère", "de": "Überbietungsrate", "es": "Tasa de sobrepuja", "ja": "過大入札率", "pt": "Taxa de sobrelance", "it": "Tasso di rilancio", "ru": "Доля завышенных ставок", "ko": "과다입찰률"},
	"绩效": {"en": "Performance", "fr": "Performance", "de": "Leistung", "es": "Rendimiento", "ja": "パフォーマンス", "pt": "Desempenho", "it": "Prestazione", "ru": "Производительность", "ko": "성과"},
	"大气": {"en": "Atmospheric", "fr": "Atmosphérique", "de": "Atmosphärisch", "es": "Atmosférico", "ja": "大気", "pt": "Atmosférico", "it": "Atmosferico", "ru": "Атмосферный", "ko": "대기"},
	"pH 值": {"en": "pH Value", "fr": "Valeur de pH", "de": "pH-Wert", "es": "Valor de pH", "ja": "pH値", "pt": "Valor de pH", "it": "Valore di pH", "ru": "Значение pH", "ko": "pH 값"},
	"食草动物": {"en": "Herbivore", "fr": "Herbivore", "de": "Pflanzenfresser", "es": "Herbívoro", "ja": "草食動物", "pt": "Herbívoro", "it": "Erbivoro", "ru": "Травоядное", "ko": "초식동물"},
	"捕食者": {"en": "Predator", "fr": "Prédateur", "de": "Räuber", "es": "Depredador", "ja": "捕食者", "pt": "Predador", "it": "Predatore", "ru": "Хищник", "ko": "포식자"},
	"度数": {"en": "Degrees", "fr": "Degrés", "de": "Grad", "es": "Grados", "ja": "度数", "pt": "Graus", "it": "Gradi", "ru": "Градусы", "ko": "도수"},
	"角度": {"en": "Angle", "fr": "Angle", "de": "Winkel", "es": "Ángulo", "ja": "角度", "pt": "Ângulo", "it": "Angolo", "ru": "Угол", "ko": "각도"},
	"消费倾向": {"en": "Consumption Propensity", "fr": "Propension à consommer", "de": "Konsumneigung", "es": "Propensión al consumo", "ja": "消費性向", "pt": "Propensão ao consumo", "it": "Propensione al consumo", "ru": "Склонность к потреблению", "ko": "소비 성향"},
	"循环效率": {"en": "Cycle Efficiency", "fr": "Rendement du cycle", "de": "Kreisprozesswirkungsgrad", "es": "Rendimiento del ciclo", "ja": "サイクル効率", "pt": "Eficiência do ciclo", "it": "Rendimento del ciclo", "ru": "КПД цикла", "ko": "사이클 효율"},
	"效率": {"en": "Efficiency", "fr": "Efficacité", "de": "Effizienz", "es": "Eficiencia", "ja": "効率", "pt": "Eficiência", "it": "Efficienza", "ru": "Эффективность", "ko": "효율"},
	"农村": {"en": "Rural", "fr": "Rural", "de": "Ländlich", "es": "Rural", "ja": "農村", "pt": "Rural", "it": "Rurale", "ru": "Сельский", "ko": "농촌"},
	"供给": {"en": "Supply", "fr": "Offre", "de": "Angebot", "es": "Oferta", "ja": "供給", "pt": "Oferta", "it": "Offerta", "ru": "Предложение", "ko": "공급"},
	"滤波后": {"en": "After Filtering", "fr": "Après filtrage", "de": "Nach Filterung", "es": "Tras filtrado", "ja": "フィルタ後", "pt": "Após filtragem", "it": "Dopo il filtraggio", "ru": "После фильтрации", "ko": "필터링 후"},
	"队长": {"en": "Queue Length", "fr": "Longueur de file", "de": "Warteschlangenlänge", "es": "Longitud de cola", "ja": "待ち行列長", "pt": "Comprimento da fila", "it": "Lunghezza della coda", "ru": "Длина очереди", "ko": "대기행렬 길이"},
	"最优": {"en": "Optimal", "fr": "Optimal", "de": "Optimal", "es": "Óptimo", "ja": "最適", "pt": "Ótimo", "it": "Ottimale", "ru": "Оптимальный", "ko": "최적"},
	"侨民": {"en": "Diaspora", "fr": "Diaspora", "de": "Diaspora", "es": "Diáspora", "ja": "ディアスポラ", "pt": "Diáspora", "it": "Diaspora", "ru": "Диаспора", "ko": "디아스포라"},
	"谱": {"en": "Spectrum", "fr": "Spectre", "de": "Spektrum", "es": "Espectro", "ja": "スペクトル", "pt": "Espectro", "it": "Spettro", "ru": "Спектр", "ko": "스펙트럼"},
	"热流量": {"en": "Heat Flow", "fr": "Flux de chaleur", "de": "Wärmestrom", "es": "Flujo de calor", "ja": "熱流量", "pt": "Fluxo de calor", "it": "Flusso di calore", "ru": "Тепловой поток", "ko": "열유량"},
	"海表": {"en": "Sea Surface", "fr": "Surface de la mer", "de": "Meeresoberfläche", "es": "Superficie del mar", "ja": "海面", "pt": "Superfície do mar", "it": "Superficie del mare", "ru": "Поверхность моря", "ko": "해표면"},
	"热源": {"en": "Heat Source", "fr": "Source de chaleur", "de": "Wärmequelle", "es": "Fuente de calor", "ja": "熱源", "pt": "Fonte de calor", "it": "Sorgente di calore", "ru": "Источник тепла", "ko": "열원"},
	"地下": {"en": "Underground", "fr": "Souterrain", "de": "Unterirdisch", "es": "Subterráneo", "ja": "地下", "pt": "Subterrâneo", "it": "Sotterraneo", "ru": "Подземный", "ko": "지하"},
	"全球": {"en": "Global", "fr": "Global", "de": "Global", "es": "Global", "ja": "全球", "pt": "Global", "it": "Globale", "ru": "Глобальный", "ko": "전지구"},
	"决策": {"en": "Decision", "fr": "Décision", "de": "Entscheidung", "es": "Decisión", "ja": "意思決定", "pt": "Decisão", "it": "Decisione", "ru": "Решение", "ko": "의사결정"},
	"锅炉": {"en": "Boiler", "fr": "Chaudière", "de": "Kessel", "es": "Caldera", "ja": "ボイラー", "pt": "Caldeira", "it": "Caldaia", "ru": "Котёл", "ko": "보일러"},
	"放电": {"en": "Discharge", "fr": "Décharge", "de": "Entladung", "es": "Descarga", "ja": "放電", "pt": "Descarga", "it": "Scarica", "ru": "Разряд", "ko": "방전"},
	"迎角": {"en": "Angle of Attack", "fr": "Angle d'attaque", "de": "Anstellwinkel", "es": "Ángulo de ataque", "ja": "迎角", "pt": "Ângulo de ataque", "it": "Angolo d'attacco", "ru": "Угол атаки", "ko": "받음각"},
	"融入": {"en": "Integration", "fr": "Intégration", "de": "Integration", "es": "Integración", "ja": "統合", "pt": "Integração", "it": "Integrazione", "ru": "Интеграция", "ko": "통합"},
	"竞拍者数": {"en": "Bidder Count", "fr": "Nombre d'enchérisseurs", "de": "Bieterzahl", "es": "Número de postores", "ja": "入札者数", "pt": "Número de licitantes", "it": "Numero di offerenti", "ru": "Число участников", "ko": "입찰자 수"},
	"协调": {"en": "Coordination", "fr": "Coordination", "de": "Koordination", "es": "Coordinación", "ja": "調整", "pt": "Coordenação", "it": "Coordinamento", "ru": "Координация", "ko": "조정"},
	"未协调": {"en": "Uncoordinated", "fr": "Non coordonné", "de": "Unkoordiniert", "es": "No coordinado", "ja": "未調整", "pt": "Não coordenado", "it": "Non coordinato", "ru": "Нескоординированный", "ko": "비조정"},
	"消费": {"en": "Consumption", "fr": "Consommation", "de": "Konsum", "es": "Consumo", "ja": "消費", "pt": "Consumo", "it": "Consumo", "ru": "Потребление", "ko": "소비"},
	"入射": {"en": "Incident", "fr": "Incident", "de": "Einfallend", "es": "Incidente", "ja": "入射", "pt": "Incidente", "it": "Incidente", "ru": "Падающий", "ko": "입사"},
	"声阻抗": {"en": "Acoustic Impedance", "fr": "Impédance acoustique", "de": "Akustische Impedanz", "es": "Impedancia acústica", "ja": "音響インピーダンス", "pt": "Impedância acústica", "it": "Impedenza acustica", "ru": "Акустический импеданс", "ko": "음향 임피던스"},
	"声速": {"en": "Sound Speed", "fr": "Vitesse du son", "de": "Schallgeschwindigkeit", "es": "Velocidad del sonido", "ja": "音速", "pt": "Velocidade do som", "it": "Velocità del suono", "ru": "Скорость звука", "ko": "음속"},
	"衰减时间": {"en": "Decay Time", "fr": "Temps de décroissance", "de": "Abklingzeit", "es": "Tiempo de decaimiento", "ja": "減衰時間", "pt": "Tempo de decaimento", "it": "Tempo di decadimento", "ru": "Время затухания", "ko": "감쇠 시간"},
	"衰减系数": {"en": "Attenuation Coeff.", "fr": "Coefficient d'atténuation", "de": "Dämpfungskoeffizient", "es": "Coef. de atenuación", "ja": "減衰係数", "pt": "Coef. de atenuação", "it": "Coeff. di attenuazione", "ru": "Коэфф. затухания", "ko": "감쇠 계수"},
	"观察": {"en": "Observe", "fr": "Observer", "de": "Beobachten", "es": "Observar", "ja": "観察", "pt": "Observar", "it": "Osservare", "ru": "Наблюдать", "ko": "관찰"},
	"收益值": {"en": "Payoff Value", "fr": "Valeur du gain", "de": "Auszahlungswert", "es": "Valor del pago", "ja": "利得値", "pt": "Valor do ganho", "it": "Valore del payoff", "ru": "Значение выигрыша", "ko": "보수 값"},
	"预期": {"en": "Expected", "fr": "Attendu", "de": "Erwartet", "es": "Esperado", "ja": "予想", "pt": "Esperado", "it": "Atteso", "ru": "Ожидаемый", "ko": "예상"},
	"实际": {"en": "Actual", "fr": "Réel", "de": "Tatsächlich", "es": "Real", "ja": "実際", "pt": "Real", "it": "Reale", "ru": "Фактический", "ko": "실제"},
	"自然": {"en": "Natural", "fr": "Naturel", "de": "Natürlich", "es": "Natural", "ja": "自然", "pt": "Natural", "it": "Naturale", "ru": "Естественный", "ko": "자연"},
	"失业": {"en": "Unemployment", "fr": "Chômage", "de": "Arbeitslosigkeit", "es": "Desempleo", "ja": "失業", "pt": "Desemprego", "it": "Disoccupazione", "ru": "Безработица", "ko": "실업"},
	"膨胀": {"en": "Expansion", "fr": "Dilatation", "de": "Ausdehnung", "es": "Expansión", "ja": "膨張", "pt": "Expansão", "it": "Espansione", "ru": "Расширение", "ko": "팽창"},
	"收缩": {"en": "Contraction", "fr": "Contraction", "de": "Kontraktion", "es": "Contracción", "ja": "収縮", "pt": "Contração", "it": "Contrazione", "ru": "Сжатие", "ko": "수축"},
	"缩放": {"en": "Scale", "fr": "Échelle", "de": "Skalierung", "es": "Escala", "ja": "スケール", "pt": "Escala", "it": "Scala", "ru": "Масштаб", "ko": "스케일"},
	"位移量": {"en": "Displacement", "fr": "Déplacement", "de": "Verschiebung", "es": "Desplazamiento", "ja": "変位量", "pt": "Deslocamento", "it": "Spostamento", "ru": "Перемещение", "ko": "변위량"},
	"闭环": {"en": "Closed-Loop", "fr": "Boucle fermée", "de": "Geschlossener Regelkreis", "es": "Lazo cerrado", "ja": "閉ループ", "pt": "Malha fechada", "it": "Anello chiuso", "ru": "Замкнутый контур", "ko": "폐루프"},
	"开环": {"en": "Open-Loop", "fr": "Boucle ouverte", "de": "Offener Regelkreis", "es": "Lazo abierto", "ja": "開ループ", "pt": "Malha aberta", "it": "Anello aperto", "ru": "Разомкнутый контур", "ko": "개루프"},
	"尺寸": {"en": "Size", "fr": "Taille", "de": "Größe", "es": "Tamaño", "ja": "サイズ", "pt": "Tamanho", "it": "Dimensione", "ru": "Размер", "ko": "크기"},
	"含噪": {"en": "Noisy", "fr": "Bruité", "de": "Verrauscht", "es": "Con ruido", "ja": "ノイズ入り", "pt": "Com ruído", "it": "Rumoroso", "ru": "Зашумлённый", "ko": "잡음 포함"},
	"角秒": {"en": "arcsec", "fr": "arcsec", "de": "Bogensekunden", "es": "arcsec", "ja": "秒角", "pt": "arcsec", "it": "arcsec", "ru": "угл. сек", "ko": "각초"},
	"种群": {"en": "Population", "fr": "Population", "de": "Population", "es": "Población", "ja": "個体群", "pt": "População", "it": "Popolazione", "ru": "Популяция", "ko": "개체군"},
	"视差": {"en": "Parallax", "fr": "Parallaxe", "de": "Parallaxe", "es": "Paralaje", "ja": "視差", "pt": "Paralaxe", "it": "Parallasse", "ru": "Параллакс", "ko": "시차"},
	"滴定剂": {"en": "Titrant", "fr": "Titrant", "de": "Titriermittel", "es": "Valorante", "ja": "滴定剤", "pt": "Titulante", "it": "Titolante", "ru": "Титрант", "ko": "적정제"},
	"末态": {"en": "Final State", "fr": "État final", "de": "Endzustand", "es": "Estado final", "ja": "終状態", "pt": "Estado final", "it": "Stato finale", "ru": "Конечное состояние", "ko": "최종 상태"},
	"折现": {"en": "Discount", "fr": "Actualisation", "de": "Diskontierung", "es": "Descuento", "ja": "割引", "pt": "Desconto", "it": "Sconto", "ru": "Дисконтирование", "ko": "할인"},
	"合成": {"en": "Synthesized", "fr": "Synthétisé", "de": "Synthetisiert", "es": "Sintetizado", "ja": "合成", "pt": "Sintetizado", "it": "Sintetizzato", "ru": "Синтезированный", "ko": "합성"},
	"参与": {"en": "Participation", "fr": "Participation", "de": "Teilnahme", "es": "Participación", "ja": "参加", "pt": "Participação", "it": "Partecipazione", "ru": "Участие", "ko": "참여"},
	"纤维": {"en": "Fiber", "fr": "Fibre", "de": "Faser", "es": "Fibra", "ja": "繊維", "pt": "Fibra", "it": "Fibra", "ru": "Волокно", "ko": "섬유"},
	"体积分数": {"en": "Volume Fraction", "fr": "Fraction volumique", "de": "Volumenanteil", "es": "Fracción volumétrica", "ja": "体積分率", "pt": "Fração volumétrica", "it": "Frazione volumica", "ru": "Объёмная доля", "ko": "부피 분율"},
	"入射角": {"en": "Incidence Angle", "fr": "Angle d'incidence", "de": "Einfallswinkel", "es": "Ángulo de incidencia", "ja": "入射角", "pt": "Ângulo de incidência", "it": "Angolo di incidenza", "ru": "Угол падения", "ko": "입사각"},
	"外部损害": {"en": "External Damage", "fr": "Dommage externe", "de": "Externer Schaden", "es": "Daño externo", "ja": "外部損害", "pt": "Dano externo", "it": "Danno esterno", "ru": "Внешний ущерб", "ko": "외부 피해"},
	"危机严重度": {"en": "Crisis Severity", "fr": "Sévérité de crise", "de": "Krisenschwere", "es": "Severidad de crisis", "ja": "危機深刻度", "pt": "Severidade de crise", "it": "Severità della crisi", "ru": "Острота кризиса", "ko": "위기 심각도"},
	"坡": {"en": "Slope", "fr": "Pente", "de": "Hang", "es": "Pendiente", "ja": "斜面", "pt": "Declive", "it": "Pendio", "ru": "Склон", "ko": "사면"},
	"总温降": {"en": "Total Temp Drop", "fr": "Baisse totale de température", "de": "Gesamter Temperaturabfall", "es": "Caída total de temperatura", "ja": "総温度低下", "pt": "Queda total de temperatura", "it": "Calo totale di temperatura", "ru": "Общее снижение температуры", "ko": "총 온도 하강"},
	"互换": {"en": "Swap", "fr": "Swap", "de": "Swap", "es": "Swap", "ja": "スワップ", "pt": "Swap", "it": "Swap", "ru": "Своп", "ko": "스왑"},
	"已调信号": {"en": "Modulated Signal", "fr": "Signal modulé", "de": "Moduliertes Signal", "es": "Señal modulada", "ja": "変調信号", "pt": "Sinal modulado", "it": "Segnale modulato", "ru": "Модулированный сигнал", "ko": "변조 신호"},
	"跨中": {"en": "Midspan", "fr": "Mi-travée", "de": "Feldmitte", "es": "Centro de vano", "ja": "スパン中央", "pt": "Meio do vão", "it": "Mezzeria", "ru": "Середина пролёта", "ko": "경간 중앙"},
	"磁感应": {"en": "Magnetic Induction", "fr": "Induction magnétique", "de": "Magnetische Induktion", "es": "Inducción magnética", "ja": "磁気誘導", "pt": "Indução magnética", "it": "Induzione magnetica", "ru": "Магнитная индукция", "ko": "자기 유도"},
	"重连": {"en": "Rewiring", "fr": "Recâblage", "de": "Neuverdrahtung", "es": "Recableado", "ja": "再配線", "pt": "Recabeamento", "it": "Ricablaggio", "ru": "Переподключение", "ko": "재배선"},
	"驻点": {"en": "Stagnation Point", "fr": "Point d'arrêt", "de": "Staupunkt", "es": "Punto de estancamiento", "ja": "よどみ点", "pt": "Ponto de estagnação", "it": "Punto di ristagno", "ru": "Точка торможения", "ko": "정체점"},
	"热流": {"en": "Heat Flux", "fr": "Flux thermique", "de": "Wärmestrom", "es": "Flujo térmico", "ja": "熱流束", "pt": "Fluxo térmico", "it": "Flusso termico", "ru": "Тепловой поток", "ko": "열유속"},
	"共振": {"en": "Resonance", "fr": "Résonance", "de": "Resonanz", "es": "Resonancia", "ja": "共振", "pt": "Ressonância", "it": "Risonanza", "ru": "Резонанс", "ko": "공진"},
	"蒙特卡洛期权": {"en": "Monte Carlo Option", "fr": "Option de Monte-Carlo", "de": "Monte-Carlo-Option", "es": "Opción de Monte Carlo", "ja": "モンテカルロオプション", "pt": "Opção de Monte Carlo", "it": "Opzione Monte Carlo", "ru": "Опцион Монте-Карло", "ko": "몬테카를로 옵션"},
	"质量比": {"en": "Mass Ratio", "fr": "Rapport de masse", "de": "Massenverhältnis", "es": "Relación de masa", "ja": "質量比", "pt": "Razão de massa", "it": "Rapporto di massa", "ru": "Отношение масс", "ko": "질량비"},
	"迁移阶梯": {"en": "Migration Steps", "fr": "Étapes de migration", "de": "Migrationsstufen", "es": "Escalones de migración", "ja": "移住段階", "pt": "Etapas de migração", "it": "Gradini di migrazione", "ru": "Ступени миграции", "ko": "이주 단계"},
	"日": {"en": "d", "fr": "j", "de": "Tage", "es": "días", "ja": "日", "pt": "dias", "it": "giorni", "ru": "дн", "ko": "일"},
	"屏上": {"en": "On Screen", "fr": "À l'écran", "de": "Auf dem Bildschirm", "es": "En pantalla", "ja": "画面上", "pt": "Na tela", "it": "Sullo schermo", "ru": "На экране", "ko": "화면상"},
	"人均": {"en": "per capita", "fr": "par habitant", "de": "pro Kopf", "es": "per cápita", "ja": "一人当たり", "pt": "per capita", "it": "pro capite", "ru": "на душу населения", "ko": "1인당"},
	"千": {"en": "k", "fr": "k", "de": "k", "es": "k", "ja": "千", "pt": "k", "it": "k", "ru": "тыс.", "ko": "천"},
	"消费量": {"en": "Consumption", "fr": "Consommation", "de": "Verbrauch", "es": "Consumo", "ja": "消費量", "pt": "Consumo", "it": "Consumo", "ru": "Потребление", "ko": "소비량"},
	"声强": {"en": "Sound Intensity", "fr": "Intensité sonore", "de": "Schallintensität", "es": "Intensidad sonora", "ja": "音響インテンシティ", "pt": "Intensidade sonora", "it": "Intensità sonora", "ru": "Интенсивность звука", "ko": "음향 세기"},
	"矩形窗": {"en": "Rectangular Window", "fr": "Fenêtre rectangulaire", "de": "Rechteckfenster", "es": "Ventana rectangular", "ja": "矩形窓", "pt": "Janela retangular", "it": "Finestra rettangolare", "ru": "Прямоугольное окно", "ko": "구형 윈도우"},
	"汉宁窗": {"en": "Hann Window", "fr": "Fenêtre de Hann", "de": "Hann-Fenster", "es": "Ventana de Hann", "ja": "ハニング窓", "pt": "Janela de Hann", "it": "Finestra di Hann", "ru": "Окно Ханна", "ko": "해닝 윈도우"},
	"汉明窗": {"en": "Hamming Window", "fr": "Fenêtre de Hamming", "de": "Hamming-Fenster", "es": "Ventana de Hamming", "ja": "ハミング窓", "pt": "Janela de Hamming", "it": "Finestra di Hamming", "ru": "Окно Хэмминга", "ko": "해밍 윈도우"},
	"达西-魏斯巴赫沿程损失": {"en": "Darcy-Weisbach Head Loss", "fr": "Perte de charge Darcy-Weisbach", "de": "Darcy-Weisbach-Verlust", "es": "Pérdida Darcy-Weisbach", "ja": "ダルシー・ワイスバッハ損失", "pt": "Perda Darcy-Weisbach", "it": "Perdita Darcy-Weisbach", "ru": "Потери Дарси-Вейсбаха", "ko": "달시-바이스바흐 손실"},
	"结果": {"en": "Result", "fr": "Résultat", "de": "Ergebnis", "es": "Resultado", "ja": "結果", "pt": "Resultado", "it": "Risultato", "ru": "Результат", "ko": "결과"},
	"等": {"en": "etc.", "fr": "etc.", "de": "usw.", "es": "etc.", "ja": "など", "pt": "etc.", "it": "ecc.", "ru": "и т.д.", "ko": "등"},
	"辐射平衡": {"en": "Radiative Balance", "fr": "Bilan radiatif", "de": "Strahlungsbilanz", "es": "Balance radiativo", "ja": "放射平衡", "pt": "Balanço radiativo", "it": "Bilancio radiativo", "ru": "Радиационный баланс", "ko": "복사 평형"},
	"种群增长": {"en": "Population Growth", "fr": "Croissance de population", "de": "Populationswachstum", "es": "Crecimiento poblacional", "ja": "個体群成長", "pt": "Crescimento populacional", "it": "Crescita di popolazione", "ru": "Рост популяции", "ko": "개체군 성장"},
	"㶲损失": {"en": "Exergy Loss", "fr": "Perte d'exergie", "de": "Exergieverlust", "es": "Pérdida de exergía", "ja": "エクセルギー損失", "pt": "Perda de exergia", "it": "Perdita di exergia", "ru": "Потери эксергии", "ko": "엑서지 손실"},
	"拟合直线": {"en": "Fitted Line", "fr": "Droite ajustée", "de": "Ausgleichsgerade", "es": "Recta ajustada", "ja": "回帰直線", "pt": "Reta ajustada", "it": "Retta di regressione", "ru": "Аппроксимирующая прямая", "ko": "회귀 직선"},
	"完全平等线": {"en": "Perfect Equality Line", "fr": "Ligne d'égalité parfaite", "de": "Perfekte Gleichheitslinie", "es": "Línea de igualdad perfecta", "ja": "完全平等線", "pt": "Linha de igualdade perfeita", "it": "Linea di perfetta uguaglianza", "ru": "Линия полного равенства", "ko": "완전 평등선"},
	"不均等分配": {"en": "Unequal Allocation", "fr": "Répartition inégale", "de": "Ungleiche Verteilung", "es": "Reparto desigual", "ja": "不平等配分", "pt": "Repartição desigual", "it": "Ripartizione disuguale", "ru": "Неравное распределение", "ko": "불평등 분배"},
	"反应商": {"en": "Reaction Quotient", "fr": "Quotient de réaction", "de": "Reaktionsquotient", "es": "Cociente de reacción", "ja": "反応商数", "pt": "Quociente de reação", "it": "Quoziente di reazione", "ru": "Коэффициент реакции", "ko": "반응 지수"},
	"链状": {"en": "Chain", "fr": "Chaîne", "de": "Kette", "es": "Cadena", "ja": "鎖状", "pt": "Cadeia", "it": "Catena", "ru": "Цепь", "ko": "사슬형"},
	"环状": {"en": "Ring", "fr": "Anneau", "de": "Ring", "es": "Anillo", "ja": "環状", "pt": "Anel", "it": "Anello", "ru": "Кольцо", "ko": "고리형"},
	"星形": {"en": "Star", "fr": "Étoile", "de": "Stern", "es": "Estrella", "ja": "星型", "pt": "Estrela", "it": "Stella", "ru": "Звезда", "ko": "별형"},
	"完全图": {"en": "Complete Graph", "fr": "Graphe complet", "de": "Vollständiger Graph", "es": "Grafo completo", "ja": "完全グラフ", "pt": "Grafo completo", "it": "Grafo completo", "ru": "Полный граф", "ko": "완전 그래프"},
	"二叉树": {"en": "Binary Tree", "fr": "Arbre binaire", "de": "Binärbaum", "es": "Árbol binario", "ja": "二分木", "pt": "Árvore binária", "it": "Albero binario", "ru": "Бинарное дерево", "ko": "이진 트리"},
	"巨分量": {"en": "Giant Component", "fr": "Composante géante", "de": "Riesenkomponente", "es": "Componente gigante", "ja": "巨大成分", "pt": "Componente gigante", "it": "Componente gigante", "ru": "Гигантская компонента", "ko": "거대 연결요소"},
	"随机故障": {"en": "Random Failure", "fr": "Panne aléatoire", "de": "Zufallsausfall", "es": "Fallo aleatorio", "ja": "ランダム故障", "pt": "Falha aleatória", "it": "Guasto casuale", "ru": "Случайный отказ", "ko": "무작위 고장"},
	"蓄意攻击": {"en": "Targeted Attack", "fr": "Attaque ciblée", "de": "Gezielter Angriff", "es": "Ataque dirigido", "ja": "意図的攻撃", "pt": "Ataque direcionado", "it": "Attacco mirato", "ru": "Целенаправленная атака", "ko": "표적 공격"},
	"订货量": {"en": "Order Quantity", "fr": "Quantité commandée", "de": "Bestellmenge", "es": "Cantidad de pedido", "ja": "発注量", "pt": "Quantidade de pedido", "it": "Quantità ordinata", "ru": "Размер заказа", "ko": "주문량"},
	"海洋表层": {"en": "Ocean Surface", "fr": "Surface océanique", "de": "Ozeanoberfläche", "es": "Superficie oceánica", "ja": "海洋表層", "pt": "Superfície oceânica", "it": "Superficie oceanica", "ru": "Поверхность океана", "ko": "해양 표층"},
	"缺口": {"en": "Gap", "fr": "Écart", "de": "Lücke", "es": "Brecha", "ja": "ギャップ", "pt": "Hiato", "it": "Gap", "ru": "Разрыв", "ko": "갭"},
	"水深": {"en": "Water Depth", "fr": "Profondeur d'eau", "de": "Wassertiefe", "es": "Profundidad del agua", "ja": "水深", "pt": "Profundidade da água", "it": "Profondità dell'acqua", "ru": "Глубина воды", "ko": "수심"},
	"数值孔径": {"en": "Numerical Aperture", "fr": "Ouverture numérique", "de": "Numerische Apertur", "es": "Apertura numérica", "ja": "開口数", "pt": "Abertura numérica", "it": "Apertura numerica", "ru": "Числовая апертура", "ko": "개구수"},
	"压缩比": {"en": "Compression Ratio", "fr": "Taux de compression", "de": "Verdichtungsverhältnis", "es": "Relación de compresión", "ja": "圧縮比", "pt": "Razão de compressão", "it": "Rapporto di compressione", "ru": "Степень сжатия", "ko": "압축비"},
	"超调量": {"en": "Overshoot", "fr": "Dépassement", "de": "Überschwingen", "es": "Sobrepaso", "ja": "オーバーシュート", "pt": "Sobressinal", "it": "Sovraelongazione", "ru": "Перерегулирование", "ko": "오버슈트"},
	"摩尔分数": {"en": "Mole Fraction", "fr": "Fraction molaire", "de": "Stoffmengenanteil", "es": "Fracción molar", "ja": "モル分率", "pt": "Fração molar", "it": "Frazione molare", "ru": "Мольная доля", "ko": "몰분율"},
	"分压": {"en": "Partial Pressure", "fr": "Pression partielle", "de": "Partialdruck", "es": "Presión parcial", "ja": "分圧", "pt": "Pressão parcial", "it": "Pressione parziale", "ru": "Парциальное давление", "ko": "부분압"},
	"空速": {"en": "Airspeed", "fr": "Vitesse air", "de": "Fluggeschwindigkeit", "es": "Velocidad del aire", "ja": "対気速度", "pt": "Velocidade do ar", "it": "Velocità dell'aria", "ru": "Воздушная скорость", "ko": "대기속도"},
	"本币": {"en": "Domestic Currency", "fr": "Monnaie nationale", "de": "Inlandswährung", "es": "Moneda nacional", "ja": "自国通貨", "pt": "Moeda nacional", "it": "Valuta nazionale", "ru": "Национальная валюта", "ko": "자국 통화"},
	"外币": {"en": "Foreign Currency", "fr": "Devise", "de": "Fremdwährung", "es": "Moneda extranjera", "ja": "外貨", "pt": "Moeda estrangeira", "it": "Valuta estera", "ru": "Иностранная валюта", "ko": "외화"},
	"内压": {"en": "Internal Pressure", "fr": "Pression interne", "de": "Innendruck", "es": "Presión interna", "ja": "内圧", "pt": "Pressão interna", "it": "Pressione interna", "ru": "Внутреннее давление", "ko": "내압"},
	"背叛激励": {"en": "Defection Incentive", "fr": "Incitation à trahir", "de": "Defektionsanreiz", "es": "Incentivo a desertar", "ja": "裏切り誘因", "pt": "Incentivo à deserção", "it": "Incentivo alla defezione", "ru": "Стимул к предательству", "ko": "배신 유인"},
	"线性基准": {"en": "Linear Baseline", "fr": "Référence linéaire", "de": "Lineare Basislinie", "es": "Referencia lineal", "ja": "線形基準", "pt": "Referência linear", "it": "Riferimento lineare", "ru": "Линейный базис", "ko": "선형 기준"},
	"合作激励": {"en": "Cooperation Incentive", "fr": "Incitation à coopérer", "de": "Kooperationsanreiz", "es": "Incentivo a cooperar", "ja": "協力誘因", "pt": "Incentivo à cooperação", "it": "Incentivo alla cooperazione", "ru": "Стимул к кооперации", "ko": "협력 유인"},
	"量化位数": {"en": "Quantization Bits", "fr": "Bits de quantification", "de": "Quantisierungsbits", "es": "Bits de cuantización", "ja": "量子化ビット", "pt": "Bits de quantização", "it": "Bit di quantizzazione", "ru": "Биты квантования", "ko": "양자화 비트"},
	"剩余量": {"en": "Remaining Amount", "fr": "Quantité restante", "de": "Restmenge", "es": "Cantidad restante", "ja": "残量", "pt": "Quantidade restante", "it": "Quantità rimanente", "ru": "Остаток", "ko": "잔량"},
	"实际风险": {"en": "Actual Risk", "fr": "Risque réel", "de": "Tatsächliches Risiko", "es": "Riesgo real", "ja": "実際リスク", "pt": "Risco real", "it": "Rischio reale", "ru": "Фактический риск", "ko": "실제 위험"},
	"感知风险": {"en": "Perceived Risk", "fr": "Risque perçu", "de": "Wahrgenommenes Risiko", "es": "Riesgo percibido", "ja": "知覚リスク", "pt": "Risco percebido", "it": "Rischio percepito", "ru": "Воспринимаемый риск", "ko": "인지 위험"},
	"剪力": {"en": "Shear Force", "fr": "Effort tranchant", "de": "Querkraft", "es": "Esfuerzo cortante", "ja": "せん断力", "pt": "Esforço cortante", "it": "Taglio", "ru": "Поперечная сила", "ko": "전단력"},
	"网格规模": {"en": "Grid Size", "fr": "Taille de grille", "de": "Gittergröße", "es": "Tamaño de cuadrícula", "ja": "グリッド規模", "pt": "Tamanho da grade", "it": "Dimensione della griglia", "ru": "Размер сетки", "ko": "격자 규모"},
	"网络规模": {"en": "Network Size", "fr": "Taille du réseau", "de": "Netzwerkgröße", "es": "Tamaño de la red", "ja": "ネットワーク規模", "pt": "Tamanho da rede", "it": "Dimensione della rete", "ru": "Размер сети", "ko": "네트워크 규모"},
	"代际": {"en": "Generational", "fr": "Générationnel", "de": "Generations-", "es": "Generacional", "ja": "世代間", "pt": "Geracional", "it": "Generazionale", "ru": "Межпоколенческий", "ko": "세대 간"},
	"位移": {"en": "Displacement", "fr": "Déplacement", "de": "Verschiebung", "es": "Desplazamiento", "ja": "変位", "pt": "Deslocamento", "it": "Spostamento", "ru": "Перемещение", "ko": "변위"},
	"翼载": {"en": "Wing Loading", "fr": "Charge alaire", "de": "Flächenbelastung", "es": "Carga alar", "ja": "翼面荷重", "pt": "Carga alar", "it": "Carico alare", "ru": "Нагрузка на крыло", "ko": "익면하중"},
	"地位排名": {"en": "Status Rank", "fr": "Rang de statut", "de": "Statusrang", "es": "Rango de estatus", "ja": "地位順位", "pt": "Ranking de status", "it": "Rango di status", "ru": "Ранг статуса", "ko": "지위 순위"},
	"颗粒粒径": {"en": "Particle Size", "fr": "Taille de particule", "de": "Partikelgröße", "es": "Tamaño de partícula", "ja": "粒子径", "pt": "Tamanho de partícula", "it": "Dimensione della particella", "ru": "Размер частиц", "ko": "입자 크기"},
	"弦长": {"en": "Chord Length", "fr": "Corde", "de": "Sehnenlänge", "es": "Cuerda", "ja": "翼弦長", "pt": "Corda", "it": "Corda", "ru": "Хорда", "ko": "시위 길이"},
	"反应时": {"en": "Reaction Time", "fr": "Temps de réaction", "de": "Reaktionszeit", "es": "Tiempo de reacción", "ja": "反応時間", "pt": "Tempo de reação", "it": "Tempo di reazione", "ru": "Время реакции", "ko": "반응 시간"},
	"需求量": {"en": "Demand", "fr": "Demande", "de": "Nachfrage", "es": "Demanda", "ja": "需要量", "pt": "Demanda", "it": "Domanda", "ru": "Спрос", "ko": "수요량"},
	"供给量": {"en": "Supply", "fr": "Offre", "de": "Angebot", "es": "Oferta", "ja": "供給量", "pt": "Oferta", "it": "Offerta", "ru": "Предложение", "ko": "공급량"},
	"伸长量": {"en": "Elongation", "fr": "Allongement", "de": "Verlängerung", "es": "Alargamiento", "ja": "伸び量", "pt": "Alongamento", "it": "Allungamento", "ru": "Удлинение", "ko": "신장량"},
	"膜厚": {"en": "Film Thickness", "fr": "Épaisseur de film", "de": "Filmdicke", "es": "Espesor de película", "ja": "膜厚", "pt": "Espessura do filme", "it": "Spessore del film", "ru": "Толщина плёнки", "ko": "막 두께"},
	"扭矩": {"en": "Torque", "fr": "Couple", "de": "Drehmoment", "es": "Par de torsión", "ja": "トルク", "pt": "Torque", "it": "Coppia", "ru": "Крутящий момент", "ko": "토크"},
	"元": {"en": "CNY", "fr": "CNY", "de": "CNY", "es": "CNY", "ja": "元", "pt": "CNY", "it": "CNY", "ru": "юаней", "ko": "위안"},
	"件": {"en": "pcs", "fr": "pcs", "de": "Stk.", "es": "pzas", "ja": "個", "pt": "unid.", "it": "pz", "ru": "шт.", "ko": "개"},
	"跳": {"en": "hops", "fr": "sauts", "de": "Sprünge", "es": "saltos", "ja": "ホップ", "pt": "saltos", "it": "salti", "ru": "переходов", "ko": "홉"},
	"倍": {"en": "×", "fr": "×", "de": "×", "es": "×", "ja": "倍", "pt": "×", "it": "×", "ru": "×", "ko": "배"},
	"条": {"en": "items", "fr": "éléments", "de": "Stk.", "es": "ítems", "ja": "本", "pt": "itens", "it": "voci", "ru": "шт.", "ko": "개"},
	"小时": {"en": "h", "fr": "h", "de": "h", "es": "h", "ja": "時間", "pt": "h", "it": "h", "ru": "ч", "ko": "시간"},
	"增益": {"en": "Gain", "fr": "Gain", "de": "Verstärkung", "es": "Ganancia", "ja": "ゲイン", "pt": "Ganho", "it": "Guadagno", "ru": "Усиление", "ko": "이득"},
	"总": {"en": "Total", "fr": "Total", "de": "Gesamt", "es": "Total", "ja": "総", "pt": "Total", "it": "Totale", "ru": "Общий", "ko": "총"},
	"反应物": {"en": "Reactant", "fr": "Réactif", "de": "Reaktant", "es": "Reactivo", "ja": "反応物", "pt": "Reagente", "it": "Reagente", "ru": "Реагент", "ko": "반응물"},
	"生成物": {"en": "Product", "fr": "Produit", "de": "Produkt", "es": "Producto", "ja": "生成物", "pt": "Produto", "it": "Prodotto", "ru": "Продукт", "ko": "생성물"},
	"平衡": {"en": "Equilibrium", "fr": "Équilibre", "de": "Gleichgewicht", "es": "Equilibrio", "ja": "平衡", "pt": "Equilíbrio", "it": "Equilibrio", "ru": "Равновесие", "ko": "평형"},
	"阻抗": {"en": "Impedance", "fr": "Impédance", "de": "Impedanz", "es": "Impedancia", "ja": "インピーダンス", "pt": "Impedância", "it": "Impedenza", "ru": "Импеданс", "ko": "임피던스"},
	"模值": {"en": "Modulus", "fr": "Module", "de": "Betrag", "es": "Módulo", "ja": "絶対値", "pt": "Módulo", "it": "Modulo", "ru": "Модуль", "ko": "크기"},
	"锚点": {"en": "Anchor", "fr": "Ancre", "de": "Anker", "es": "Ancla", "ja": "アンカー", "pt": "Âncora", "it": "Ancora", "ru": "Якорь", "ko": "기준점"},
	"任务": {"en": "Task", "fr": "Tâche", "de": "Aufgabe", "es": "Tarea", "ja": "タスク", "pt": "Tarefa", "it": "Compito", "ru": "Задача", "ko": "과제"},
	"海拔": {"en": "Elevation", "fr": "Altitude", "de": "Höhenlage", "es": "Altitud", "ja": "標高", "pt": "Altitude", "it": "Altitudine", "ru": "Высота", "ko": "고도"},
	"气温": {"en": "Air Temperature", "fr": "Température de l'air", "de": "Lufttemperatur", "es": "Temperatura del aire", "ja": "気温", "pt": "Temperatura do ar", "it": "Temperatura dell'aria", "ru": "Температура воздуха", "ko": "기온"},
	"相变分数": {"en": "Phase Fraction", "fr": "Fraction de phase", "de": "Phasenanteil", "es": "Fracción de fase", "ja": "相変態分率", "pt": "Fração de fase", "it": "Frazione di fase", "ru": "Доля фазы", "ko": "상변태 분율"},
	"变形量": {"en": "Deformation", "fr": "Déformation", "de": "Verformung", "es": "Deformación", "ja": "変形量", "pt": "Deformação", "it": "Deformazione", "ru": "Деформация", "ko": "변형량"},
	"参数": {"en": "Parameter", "fr": "Paramètre", "de": "Parameter", "es": "Parámetro", "ja": "パラメータ", "pt": "Parâmetro", "it": "Parametro", "ru": "Параметр", "ko": "파라미터"},
	"关联": {"en": "Link", "fr": "Lien", "de": "Verknüpfung", "es": "Vínculo", "ja": "関連", "pt": "Vínculo", "it": "Collegamento", "ru": "Связь", "ko": "연관"},
	"弯矩": {"en": "Bending Moment", "fr": "Moment fléchissant", "de": "Biegemoment", "es": "Momento flector", "ja": "曲げモーメント", "pt": "Momento fletor", "it": "Momento flettente", "ru": "Изгибающий момент", "ko": "휨모멘트"},
	"工资差": {"en": "Wage Gap", "fr": "Écart salarial", "de": "Lohngefälle", "es": "Brecha salarial", "ja": "賃金差", "pt": "Diferença salarial", "it": "Divario salariale", "ru": "Разница зарплат", "ko": "임금 격차"},
	"杆长": {"en": "Rod Length", "fr": "Longueur de tige", "de": "Stablänge", "es": "Longitud de barra", "ja": "棒長", "pt": "Comprimento da haste", "it": "Lunghezza dell'asta", "ru": "Длина стержня", "ko": "막대 길이"},
	"共轭": {"en": "Conjugate", "fr": "Conjugué", "de": "Konjugiert", "es": "Conjugado", "ja": "共役", "pt": "Conjugado", "it": "Coniugato", "ru": "Сопряжённый", "ko": "공액"},
	"幅频响应": {"en": "Magnitude Response", "fr": "Réponse en amplitude", "de": "Amplitudengang", "es": "Respuesta de amplitud", "ja": "振幅応答", "pt": "Resposta de amplitude", "it": "Risposta in ampiezza", "ru": "АЧХ", "ko": "진폭 응답"},
	"梁长": {"en": "Beam Length", "fr": "Longueur de poutre", "de": "Balkenlänge", "es": "Longitud de viga", "ja": "梁長", "pt": "Comprimento da viga", "it": "Lunghezza della trave", "ru": "Длина балки", "ko": "보 길이"},
	"前车位置": {"en": "Leading Vehicle Position", "fr": "Position du véhicule précédent", "de": "Position des Vorderfahrzeugs", "es": "Posición del vehículo delantero", "ja": "先行車位置", "pt": "Posição do veículo da frente", "it": "Posizione del veicolo anteriore", "ru": "Позиция лидера", "ko": "선행차 위치"},
	"跟驰车位置": {"en": "Following Vehicle Position", "fr": "Position du suiveur", "de": "Position des Folgefahrzeugs", "es": "Posición del seguidor", "ja": "追従車位置", "pt": "Posição do seguidor", "it": "Posizione del veicolo inseguitore", "ru": "Позиция ведомого", "ko": "추종차 위치"},
	"大气碳": {"en": "Atmospheric Carbon", "fr": "Carbone atmosphérique", "de": "Atmosphärischer Kohlenstoff", "es": "Carbono atmosférico", "ja": "大気炭素", "pt": "Carbono atmosférico", "it": "Carbonio atmosferico", "ru": "Атмосферный углерод", "ko": "대기 탄소"},
	"表层海洋碳": {"en": "Surface Ocean Carbon", "fr": "Carbone océanique de surface", "de": "Oberflächen-Ozeankohlenstoff", "es": "Carbono oceánico superficial", "ja": "表層海洋炭素", "pt": "Carbono oceânico superficial", "it": "Carbonio oceanico superficiale", "ru": "Углерод поверхностного океана", "ko": "표층 해양 탄소"},
	"深海碳": {"en": "Deep Ocean Carbon", "fr": "Carbone océanique profond", "de": "Tiefsee-Kohlenstoff", "es": "Carbono oceánico profundo", "ja": "深海炭素", "pt": "Carbono oceânico profundo", "it": "Carbonio oceanico profondo", "ru": "Глубинный углерод океана", "ko": "심해 탄소"},
	"双方强硬": {"en": "Both Tough", "fr": "Les deux durs", "de": "Beide hart", "es": "Ambos duros", "ja": "両者強硬", "pt": "Ambos duros", "it": "Entrambi duri", "ru": "Оба жёсткие", "ko": "양쪽 강경"},
	"云量": {"en": "Cloud Cover", "fr": "Nébulosité", "de": "Bewölkung", "es": "Nubosidad", "ja": "雲量", "pt": "Nebulosidade", "it": "Nuvolosità", "ru": "Облачность", "ko": "운량"},
	"时期": {"en": "Period", "fr": "Période", "de": "Zeitraum", "es": "Período", "ja": "時期", "pt": "Período", "it": "Periodo", "ru": "Период", "ko": "시기"},
	"上限": {"en": "Upper Bound", "fr": "Borne supérieure", "de": "Obergrenze", "es": "Límite superior", "ja": "上限", "pt": "Limite superior", "it": "Limite superiore", "ru": "Верхняя граница", "ko": "상한"},
	"下限": {"en": "Lower Bound", "fr": "Borne inférieure", "de": "Untergrenze", "es": "Límite inferior", "ja": "下限", "pt": "Limite inferior", "it": "Limite inferiore", "ru": "Нижняя граница", "ko": "하한"},
	"本息合计": {"en": "Principal + Interest", "fr": "Capital + intérêts", "de": "Kapital + Zinsen", "es": "Capital + intereses", "ja": "元利合計", "pt": "Principal + juros", "it": "Capitale + interessi", "ru": "Основная сумма + проценты", "ko": "원리금 합계"},
	"最优拥堵费": {"en": "Optimal Congestion Fee", "fr": "Péage optimal", "de": "Optimale Staumaut", "es": "Peaje óptimo", "ja": "最適混雑料金", "pt": "Pedágio ótimo", "it": "Pedaggio ottimale", "ru": "Оптимальная плата за заторы", "ko": "최적 혼잡통행료"},
	"矩形脉冲": {"en": "Rectangular Pulse", "fr": "Impulsion rectangulaire", "de": "Rechteckimpuls", "es": "Pulso rectangular", "ja": "矩形パルス", "pt": "Pulso retangular", "it": "Impulso rettangolare", "ru": "Прямоугольный импульс", "ko": "구형 펄스"},
	"卷积结果": {"en": "Convolution Result", "fr": "Résultat de convolution", "de": "Faltungsergebnis", "es": "Resultado de convolución", "ja": "畳み込み結果", "pt": "Resultado de convolução", "it": "Risultato di convoluzione", "ru": "Результат свёртки", "ko": "합성곱 결과"},
	"红移": {"en": "Redshift", "fr": "Décalage vers le rouge", "de": "Rotverschiebung", "es": "Corrimiento al rojo", "ja": "赤方偏移", "pt": "Desvio para o vermelho", "it": "Redshift", "ru": "Красное смещение", "ko": "적색편이"},
	"产量": {"en": "Output", "fr": "Production", "de": "Produktion", "es": "Producción", "ja": "産出", "pt": "Produção", "it": "Produzione", "ru": "Выпуск", "ko": "생산량"},
	"静止板": {"en": "Static Plate", "fr": "Plaque fixe", "de": "Feste Platte", "es": "Placa fija", "ja": "静止板", "pt": "Placa fixa", "it": "Piastra fissa", "ru": "Неподвижная пластина", "ko": "정지판"},
	"位置": {"en": "Position", "fr": "Position", "de": "Position", "es": "Posición", "ja": "位置", "pt": "Posição", "it": "Posizione", "ru": "Положение", "ko": "위치"},
	"库仑力": {"en": "Coulomb Force", "fr": "Force de Coulomb", "de": "Coulombkraft", "es": "Fuerza de Coulomb", "ja": "クーロン力", "pt": "Força de Coulomb", "it": "Forza di Coulomb", "ru": "Кулоновская сила", "ko": "쿨롱 힘"},
	"滞后": {"en": "Lag", "fr": "Retard", "de": "Verzögerung", "es": "Retraso", "ja": "ラグ", "pt": "Atraso", "it": "Ritardo", "ru": "Запаздывание", "ko": "지연"},
	"文化多样性": {"en": "Cultural Diversity", "fr": "Diversité culturelle", "de": "Kulturelle Vielfalt", "es": "Diversidad cultural", "ja": "文化多様性", "pt": "Diversidade cultural", "it": "Diversità culturale", "ru": "Культурное разнообразие", "ko": "문화 다양성"},
	"冲击功": {"en": "Impact Energy", "fr": "Énergie de choc", "de": "Schlagenergie", "es": "Energía de impacto", "ja": "衝撃エネルギー", "pt": "Energia de impacto", "it": "Energia d'urto", "ru": "Энергия удара", "ko": "충격 에너지"},
	"久期": {"en": "Duration", "fr": "Duration", "de": "Duration", "es": "Duración", "ja": "デュレーション", "pt": "Duration", "it": "Duration", "ru": "Дюрация", "ko": "듀레이션"},
	"凸性": {"en": "Convexity", "fr": "Convexité", "de": "Konvexität", "es": "Convexidad", "ja": "凸性", "pt": "Convexidade", "it": "Convessità", "ru": "Выпуклость", "ko": "볼록성"},
	"赤道海温异常": {"en": "Equatorial SST Anomaly", "fr": "Anomalie de TSM équatoriale", "de": "Äquatoriale SST-Anomalie", "es": "Anomalía de TSM ecuatorial", "ja": "赤道海面水温偏差", "pt": "Anomalia de TSM equatorial", "it": "Anomalia SST equatoriale", "ru": "Аномалия экваториальной ТПО", "ko": "적도 해수온 편차"},
	"热含量异常": {"en": "Heat Content Anomaly", "fr": "Anomalie de contenu thermique", "de": "Wärmeinhaltsanomalie", "es": "Anomalía de contenido térmico", "ja": "熱含有量偏差", "pt": "Anomalia de conteúdo térmico", "it": "Anomalia di contenuto termico", "ru": "Аномалия теплосодержания", "ko": "열함량 편차"},
	"终温": {"en": "Final Temperature", "fr": "Température finale", "de": "Endtemperatur", "es": "Temperatura final", "ja": "終温度", "pt": "Temperatura final", "it": "Temperatura finale", "ru": "Конечная температура", "ko": "최종 온도"},
	"感应电动势": {"en": "Induced EMF", "fr": "FEM induite", "de": "Induzierte EMK", "es": "FEM inducida", "ja": "誘導起電力", "pt": "FEM induzida", "it": "FEM indotta", "ru": "ЭДС индукции", "ko": "유도 기전력"},
	"合成方波": {"en": "Synthesized Square Wave", "fr": "Onde carrée synthétisée", "de": "Synthetisierte Rechteckwelle", "es": "Onda cuadrada sintetizada", "ja": "合成方形波", "pt": "Onda quadrada sintetizada", "it": "Onda quadra sintetizzata", "ru": "Синтезированная прямоугольная волна", "ko": "합성 구형파"},
	"场景": {"en": "Scenario", "fr": "Scénario", "de": "Szenario", "es": "Escenario", "ja": "シナリオ", "pt": "Cenário", "it": "Scenario", "ru": "Сценарий", "ko": "시나리오"},
	"博弈值": {"en": "Game Value", "fr": "Valeur du jeu", "de": "Spielwert", "es": "Valor del juego", "ja": "ゲーム値", "pt": "Valor do jogo", "it": "Valore del gioco", "ru": "Цена игры", "ko": "게임 값"},
	"相数": {"en": "Phase Count", "fr": "Nombre de phases", "de": "Phasenzahl", "es": "Número de fases", "ja": "相数", "pt": "Número de fases", "it": "Numero di fasi", "ru": "Число фаз", "ko": "상 수"},
	"全球增温": {"en": "Global Warming", "fr": "Réchauffement global", "de": "Globale Erwärmung", "es": "Calentamiento global", "ja": "地球温暖化", "pt": "Aquecimento global", "it": "Riscaldamento globale", "ru": "Глобальное потепление", "ko": "지구 온난화"},
	"水位降深": {"en": "Drawdown", "fr": "Rabattement", "de": "Absenkung", "es": "Descenso del nivel", "ja": "水位低下", "pt": "Rebaixamento", "it": "Abbassamento", "ru": "Понижение уровня", "ko": "수위 강하"},
	"传热单元数": {"en": "NTU", "fr": "NTU", "de": "NTU", "es": "NTU", "ja": "NTU", "pt": "NTU", "it": "NTU", "ru": "NTU", "ko": "NTU"},
	"应变": {"en": "Strain", "fr": "Déformation", "de": "Dehnung", "es": "Deformación", "ja": "ひずみ", "pt": "Deformação", "it": "Deformazione", "ru": "Деформация", "ko": "변형률"},
	"上游": {"en": "Upstream", "fr": "Amont", "de": "Oberstrom", "es": "Aguas arriba", "ja": "上流", "pt": "Montante", "it": "A monte", "ru": "Вверх по потоку", "ko": "상류"},
	"弗劳德数": {"en": "Froude Number", "fr": "Nombre de Froude", "de": "Froude-Zahl", "es": "Número de Froude", "ja": "フルード数", "pt": "Número de Froude", "it": "Numero di Froude", "ru": "Число Фруда", "ko": "프루드 수"},
	"共轭水深比": {"en": "Conjugate Depth Ratio", "fr": "Rapport des tirants conjugués", "de": "Konjugiertes Tiefenverhältnis", "es": "Relación de calados conjugados", "ja": "共役水深比", "pt": "Razão de profundidades conjugadas", "it": "Rapporto dei tiranti coniugati", "ru": "Отношение сопряжённых глубин", "ko": "공액 수심비"},
	"效应量": {"en": "Effect Size", "fr": "Taille d'effet", "de": "Effektgröße", "es": "Tamaño del efecto", "ja": "効果量", "pt": "Tamanho do efeito", "it": "Dimensione dell'effetto", "ru": "Размер эффекта", "ko": "효과 크기"},
	"检验功效": {"en": "Power", "fr": "Puissance", "de": "Teststärke", "es": "Potencia", "ja": "検出力", "pt": "Poder", "it": "Potenza", "ru": "Мощность", "ko": "검정력"},
	"脉冲响应": {"en": "Impulse Response", "fr": "Réponse impulsionnelle", "de": "Impulsantwort", "es": "Respuesta al impulso", "ja": "インパルス応答", "pt": "Resposta ao impulso", "it": "Risposta all'impulso", "ru": "Импульсная характеристика", "ko": "임펄스 응답"},
	"商品": {"en": "Good", "fr": "Bien", "de": "Gut", "es": "Bien", "ja": "財", "pt": "Bem", "it": "Bene", "ru": "Товар", "ko": "재화"},
	"最优订货量": {"en": "Optimal Order Quantity", "fr": "Quantité de commande optimale", "de": "Optimale Bestellmenge", "es": "Cantidad óptima de pedido", "ja": "最適発注量", "pt": "Quantidade ótima de pedido", "it": "Quantità ottimale di ordine", "ru": "Оптимальный размер заказа", "ko": "최적 주문량"},
	"地表回升": {"en": "Surface Rebound", "fr": "Rebond de surface", "de": "Oberflächenrückprall", "es": "Rebote superficial", "ja": "地表回復", "pt": "Rebote superficial", "it": "Rimbalzo superficiale", "ru": "Подъём поверхности", "ko": "지표 융기"},
	"背包容量": {"en": "Knapsack Capacity", "fr": "Capacité du sac", "de": "Rucksackkapazität", "es": "Capacidad de la mochila", "ja": "ナップサック容量", "pt": "Capacidade da mochila", "it": "Capacità dello zaino", "ru": "Вместимость рюкзака", "ko": "배낭 용량"},
	"初始": {"en": "Initial", "fr": "Initial", "de": "Anfangs-", "es": "Inicial", "ja": "初期", "pt": "Inicial", "it": "Iniziale", "ru": "Начальный", "ko": "초기"},
	"像距": {"en": "Image Distance", "fr": "Distance image", "de": "Bildweite", "es": "Distancia de imagen", "ja": "像距離", "pt": "Distância da imagem", "it": "Distanza dell'immagine", "ru": "Расстояние до изображения", "ko": "상 거리"},
	"合金成分": {"en": "Alloy Composition", "fr": "Composition de l'alliage", "de": "Legierungszusammensetzung", "es": "Composición de la aleación", "ja": "合金組成", "pt": "Composição da liga", "it": "Composizione della lega", "ru": "Состав сплава", "ko": "합금 조성"},
	"α 相含量": {"en": "α Phase Fraction", "fr": "Fraction de phase α", "de": "α-Phasenanteil", "es": "Fracción de fase α", "ja": "α相分率", "pt": "Fração de fase α", "it": "Frazione di fase α", "ru": "Доля α-фазы", "ko": "α상 분율"},
	"β 相含量": {"en": "β Phase Fraction", "fr": "Fraction de phase β", "de": "β-Phasenanteil", "es": "Fracción de fase β", "ja": "β相分率", "pt": "Fração de fase β", "it": "Frazione di fase β", "ru": "Доля β-фазы", "ko": "β상 분율"},
	"共享资源": {"en": "Shared Resource", "fr": "Ressource partagée", "de": "Gemeinsame Ressource", "es": "Recurso compartido", "ja": "共有資源", "pt": "Recurso compartilhado", "it": "Risorsa condivisa", "ru": "Общий ресурс", "ko": "공유 자원"},
	"地表平衡温度": {"en": "Surface Equilibrium Temperature", "fr": "Température d'équilibre de surface", "de": "Oberflächen-Gleichgewichtstemperatur", "es": "Temperatura de equilibrio superficial", "ja": "地表平衡温度", "pt": "Temperatura de equilíbrio superficial", "it": "Temperatura di equilibrio superficiale", "ru": "Равновесная температура поверхности", "ko": "지표 평형 온도"},
	"冷源温度": {"en": "Cold-Source Temperature", "fr": "Température de source froide", "de": "Kältequellentemperatur", "es": "Temperatura de fuente fría", "ja": "冷源温度", "pt": "Temperatura da fonte fria", "it": "Temperatura della sorgente fredda", "ru": "Температура холодного источника", "ko": "저온원 온도"},
	"万": {"en": "10k", "fr": "10k", "de": "10k", "es": "10k", "ja": "万", "pt": "10k", "it": "10k", "ru": "10 тыс.", "ko": "만"},
	"万人": {"en": "10k people", "fr": "10k pers.", "de": "10k Pers.", "es": "10k pers.", "ja": "万人", "pt": "10k pess.", "it": "10k pers.", "ru": "10 тыс. чел.", "ko": "만 명"},
	"亿元": {"en": "100M CNY", "fr": "100M CNY", "de": "100M CNY", "es": "100M CNY", "ja": "億元", "pt": "100M CNY", "it": "100M CNY", "ru": "100 млн юаней", "ko": "억 위안"},
	"分钟": {"en": "min", "fr": "min", "de": "min", "es": "min", "ja": "分", "pt": "min", "it": "min", "ru": "мин", "ko": "분"},
	"辆": {"en": "veh", "fr": "véh", "de": "Fzg", "es": "veh", "ja": "台", "pt": "veíc", "it": "veic", "ru": "авт.", "ko": "대"},
	"次": {"en": "times", "fr": "fois", "de": "mal", "es": "veces", "ja": "回", "pt": "vezes", "it": "volte", "ru": "раз", "ko": "회"},
	"步": {"en": "steps", "fr": "pas", "de": "Schritte", "es": "pasos", "ja": "ステップ", "pt": "passos", "it": "passi", "ru": "шагов", "ko": "걸음"},
	"个": {"en": "units", "fr": "unités", "de": "St.", "es": "uds.", "ja": "個", "pt": "unid.", "it": "unità", "ru": "шт.", "ko": "개"},
	"单位": {"en": "unit", "fr": "unité", "de": "Einheit", "es": "unidad", "ja": "単位", "pt": "unidade", "it": "unità", "ru": "единица", "ko": "단위"},
	"时间单位": {"en": "time unit", "fr": "unité de temps", "de": "Zeiteinheit", "es": "unidad de tiempo", "ja": "時間単位", "pt": "unidade de tempo", "it": "unità di tempo", "ru": "единица времени", "ko": "시간 단위"},
	"吨": {"en": "t", "fr": "t", "de": "t", "es": "t", "ja": "t", "pt": "t", "it": "t", "ru": "т", "ko": "톤"},
	"公顷": {"en": "ha", "fr": "ha", "de": "ha", "es": "ha", "ja": "ha", "pt": "ha", "it": "ha", "ru": "га", "ko": "헥타르"},
	"流速": {"en": "Flow Velocity", "fr": "Vitesse d'écoulement", "de": "Strömungsgeschwindigkeit", "es": "Velocidad de flujo", "ja": "流速", "pt": "Velocidade de escoamento", "it": "Velocità del flusso", "ru": "Скорость потока", "ko": "유속"},
	"温差": {"en": "Temp Difference", "fr": "Écart de température", "de": "Temperaturdifferenz", "es": "Diferencia de temperatura", "ja": "温度差", "pt": "Diferença de temperatura", "it": "Differenza di temperatura", "ru": "Разность температур", "ko": "온도차"},
	"目标值": {"en": "Target", "fr": "Valeur cible", "de": "Sollwert", "es": "Valor objetivo", "ja": "目標値", "pt": "Valor alvo", "it": "Valore obiettivo", "ru": "Целевое значение", "ko": "목표값"},
	"动压": {"en": "Dynamic Pressure", "fr": "Pression dynamique", "de": "Staudruck", "es": "Presión dinámica", "ja": "動圧", "pt": "Pressão dinâmica", "it": "Pressione dinamica", "ru": "Скоростной напор", "ko": "동압"},
	"管径": {"en": "Pipe Diameter", "fr": "Diamètre de conduite", "de": "Rohrdurchmesser", "es": "Diámetro de tubería", "ja": "管径", "pt": "Diâmetro do tubo", "it": "Diametro del tubo", "ru": "Диаметр трубы", "ko": "관경"},
	"日出行量": {"en": "Daily Trips", "fr": "Déplacements quotidiens", "de": "Tägliche Fahrten", "es": "Viajes diarios", "ja": "日出行量", "pt": "Viagens diárias", "it": "Viaggi giornalieri", "ru": "Суточные поездки", "ko": "일 통행량"},
	"车速": {"en": "Vehicle Speed", "fr": "Vitesse du véhicule", "de": "Fahrzeuggeschwindigkeit", "es": "Velocidad del vehículo", "ja": "車速", "pt": "Velocidade do veículo", "it": "Velocità del veicolo", "ru": "Скорость автомобиля", "ko": "차속"},
	"竞拍者": {"en": "Bidder", "fr": "Enchérisseur", "de": "Bieter", "es": "Postor", "ja": "入札者", "pt": "Licitante", "it": "Offerente", "ru": "Участник торгов", "ko": "입찰자"},
	"交通需求": {"en": "Traffic Demand", "fr": "Demande de trafic", "de": "Verkehrsnachfrage", "es": "Demanda de tráfico", "ja": "交通需要", "pt": "Demanda de tráfego", "it": "Domanda di traffico", "ru": "Транспортный спрос", "ko": "교통 수요"},
	"沿程水头损失": {"en": "Friction Head Loss", "fr": "Perte de charge linéaire", "de": "Strömungsverlust", "es": "Pérdida de carga", "ja": "沿程水頭損失", "pt": "Perda de carga", "it": "Perdita di carico", "ru": "Потери напора по длине", "ko": "마찰 수두손실"},
	"全球温升": {"en": "Global Warming", "fr": "Réchauffement global", "de": "Globale Erwärmung", "es": "Calentamiento global", "ja": "地球温暖化", "pt": "Aquecimento global", "it": "Riscaldamento globale", "ru": "Глобальное потепление", "ko": "지구 온난화"},
	"气压": {"en": "Air Pressure", "fr": "Pression atmosphérique", "de": "Luftdruck", "es": "Presión atmosférica", "ja": "気圧", "pt": "Pressão atmosférica", "it": "Pressione atmosferica", "ru": "Атмосферное давление", "ko": "기압"},
	"物距": {"en": "Object Distance", "fr": "Distance objet", "de": "Gegenstandsweite", "es": "Distancia objeto", "ja": "物体距離", "pt": "Distância objeto", "it": "Distanza oggetto", "ru": "Расстояние до объекта", "ko": "물체 거리"},
	"采样点": {"en": "Sample Point", "fr": "Point d'échantillonnage", "de": "Abtastpunkt", "es": "Punto de muestreo", "ja": "標本点", "pt": "Ponto de amostragem", "it": "Punto di campionamento", "ru": "Точка выборки", "ko": "표본점"},
	"滤波": {"en": "Filtered", "fr": "Filtré", "de": "Gefiltert", "es": "Filtrado", "ja": "フィルタ後", "pt": "Filtrado", "it": "Filtrato", "ru": "Отфильтрованный", "ko": "필터링"},
	"滤波窗口": {"en": "Filter Window", "fr": "Fenêtre de filtrage", "de": "Filterfenster", "es": "Ventana de filtrado", "ja": "フィルタ窓", "pt": "Janela de filtro", "it": "Finestra di filtro", "ru": "Окно фильтра", "ko": "필터 윈도우"},
	"资产": {"en": "Asset", "fr": "Actif", "de": "Vermögenswert", "es": "Activo", "ja": "資産", "pt": "Ativo", "it": "Asset", "ru": "Актив", "ko": "자산"},
	"权重": {"en": "Weight", "fr": "Poids", "de": "Gewicht", "es": "Peso", "ja": "重み", "pt": "Peso", "it": "Peso", "ru": "Вес", "ko": "가중치"},
	"发车间隔": {"en": "Headway", "fr": "Intervalle de départ", "de": "Abfahrtsintervall", "es": "Intervalo de salida", "ja": "発車間隔", "pt": "Intervalo de partida", "it": "Intervallo di partenza", "ru": "Интервал отправления", "ko": "배차 간격"},
	"提议者所得": {"en": "Proposer Gain", "fr": "Gain du proposeur", "de": "Gewinn des Vorschlagenden", "es": "Ganancia del proponente", "ja": "提案者利得", "pt": "Ganho do proponente", "it": "Guadagno del proponente", "ru": "Выигрыш предлагающего", "ko": "제안자 몫"},
	"风速": {"en": "Wind Speed", "fr": "Vitesse du vent", "de": "Windgeschwindigkeit", "es": "Velocidad del viento", "ja": "風速", "pt": "Velocidade do vento", "it": "Velocità del vento", "ru": "Скорость ветра", "ko": "풍속"},
	"年份": {"en": "Year", "fr": "Année", "de": "Jahr", "es": "Año", "ja": "年", "pt": "Ano", "it": "Anno", "ru": "Год", "ko": "연도"},
	"反照率": {"en": "Albedo", "fr": "Albédo", "de": "Albedo", "es": "Albedo", "ja": "アルベド", "pt": "Albedo", "it": "Albedo", "ru": "Альбедо", "ko": "알베도"},
	"利率": {"en": "Interest Rate", "fr": "Taux d'intérêt", "de": "Zinssatz", "es": "Tasa de interés", "ja": "金利", "pt": "Taxa de juros", "it": "Tasso di interesse", "ru": "Процентная ставка", "ko": "금리"},
	"均衡产出": {"en": "Equilibrium Output", "fr": "Production d'équilibre", "de": "Gleichgewichtsproduktion", "es": "Producción de equilibrio", "ja": "均衡産出", "pt": "Produção de equilíbrio", "it": "Produzione di equilibrio", "ru": "Равновесный выпуск", "ko": "균형 산출"},
	"等待": {"en": "Wait", "fr": "Attente", "de": "Wartezeit", "es": "Espera", "ja": "待ち", "pt": "Espera", "it": "Attesa", "ru": "Ожидание", "ko": "대기"},
	"行程": {"en": "Trip", "fr": "Trajet", "de": "Fahrt", "es": "Viaje", "ja": "トリップ", "pt": "Viagem", "it": "Viaggio", "ru": "Поездка", "ko": "통행"},
"温度": {"en": "Temperature", "fr": "Température", "de": "Temperatur", "es": "Temperatura", "ja": "温度", "pt": "Temperatura", "it": "Temperatura", "ru": "Температура", "ko": "온도"},
	"距离": {"en": "Distance", "fr": "Distance", "de": "Abstand", "es": "Distancia", "ja": "距離", "pt": "Distância", "it": "Distanza", "ru": "Расстояние", "ko": "거리"},
	"密度": {"en": "Density", "fr": "Densité", "de": "Dichte", "es": "Densidad", "ja": "密度", "pt": "Densidade", "it": "Densità", "ru": "Плотность", "ko": "밀도"},
	"速度": {"en": "Velocity", "fr": "Vitesse", "de": "Geschwindigkeit", "es": "Velocidad", "ja": "速度", "pt": "Velocidade", "it": "Velocità", "ru": "Скорость", "ko": "속도"},
	"电流": {"en": "Current", "fr": "Courant", "de": "Strom", "es": "Corriente", "ja": "電流", "pt": "Corrente", "it": "Corrente", "ru": "Ток", "ko": "전류"},
	"电压": {"en": "Voltage", "fr": "Tension", "de": "Spannung", "es": "Tensión", "ja": "電圧", "pt": "Tensão", "it": "Tensione", "ru": "Напряжение", "ko": "전압"},
	"能量": {"en": "Energy", "fr": "Énergie", "de": "Energie", "es": "Energía", "ja": "エネルギー", "pt": "Energia", "it": "Energia", "ru": "Энергия", "ko": "에너지"},
	"应力": {"en": "Stress", "fr": "Contrainte", "de": "Spannung", "es": "Esfuerzo", "ja": "応力", "pt": "Tensão", "it": "Sforzo", "ru": "Напряжение", "ko": "응력"},
	"功率": {"en": "Power", "fr": "Puissance", "de": "Leistung", "es": "Potencia", "ja": "出力", "pt": "Potência", "it": "Potenza", "ru": "Мощность", "ko": "출력"},
	"流量": {"en": "Flow Rate", "fr": "Débit", "de": "Durchfluss", "es": "Caudal", "ja": "流量", "pt": "Vazão", "it": "Portata", "ru": "Расход", "ko": "유량"},
	"频率": {"en": "Frequency", "fr": "Fréquence", "de": "Frequenz", "es": "Frecuencia", "ja": "周波数", "pt": "Frequência", "it": "Frequenza", "ru": "Частота", "ko": "주파수"},
	"时间": {"en": "Time", "fr": "Temps", "de": "Zeit", "es": "Tiempo", "ja": "時間", "pt": "Tempo", "it": "Tempo", "ru": "Время", "ko": "시간"},
	"强度": {"en": "Intensity", "fr": "Intensité", "de": "Intensität", "es": "Intensidad", "ja": "強度", "pt": "Intensidade", "it": "Intensità", "ru": "Интенсивность", "ko": "강도"},
	"数量": {"en": "Count", "fr": "Nombre", "de": "Anzahl", "es": "Número", "ja": "数", "pt": "Número", "it": "Numero", "ru": "Число", "ko": "수"},
	"占比": {"en": "Share", "fr": "Part", "de": "Anteil", "es": "Proporción", "ja": "割合", "pt": "Participação", "it": "Quota", "ru": "Доля", "ko": "비중"},
	"比例": {"en": "Ratio", "fr": "Rapport", "de": "Verhältnis", "es": "Proporción", "ja": "比率", "pt": "Razão", "it": "Rapporto", "ru": "Отношение", "ko": "비율"},
	"概率": {"en": "Probability", "fr": "Probabilité", "de": "Wahrscheinlichkeit", "es": "Probabilidad", "ja": "確率", "pt": "Probabilidade", "it": "Probabilità", "ru": "Вероятность", "ko": "확률"},
	"收益": {"en": "Payoff", "fr": "Gain", "de": "Auszahlung", "es": "Pago", "ja": "利得", "pt": "Ganho", "it": "Payoff", "ru": "Выигрыш", "ko": "보수"},
	"成本": {"en": "Cost", "fr": "Coût", "de": "Kosten", "es": "Coste", "ja": "コスト", "pt": "Custo", "it": "Costo", "ru": "Издержки", "ko": "비용"},
	"价值": {"en": "Value", "fr": "Valeur", "de": "Wert", "es": "Valor", "ja": "価値", "pt": "Valor", "it": "Valore", "ru": "Ценность", "ko": "가치"},
	"价格": {"en": "Price", "fr": "Prix", "de": "Preis", "es": "Precio", "ja": "価格", "pt": "Preço", "it": "Prezzo", "ru": "Цена", "ko": "가격"},
	"输出": {"en": "Output", "fr": "Sortie", "de": "Ausgang", "es": "Salida", "ja": "出力", "pt": "Saída", "it": "Uscita", "ru": "Выход", "ko": "출력"},
	"输入": {"en": "Input", "fr": "Entrée", "de": "Eingang", "es": "Entrada", "ja": "入力", "pt": "Entrada", "it": "Ingresso", "ru": "Вход", "ko": "입력"},
	"平均": {"en": "Mean", "fr": "Moyenne", "de": "Mittelwert", "es": "Media", "ja": "平均", "pt": "Média", "it": "Media", "ru": "Среднее", "ko": "평균"},
	"最大": {"en": "Max", "fr": "Max", "de": "Max", "es": "Máx.", "ja": "最大", "pt": "Máx.", "it": "Max", "ru": "Макс.", "ko": "최대"},
	"最小": {"en": "Min", "fr": "Min", "de": "Min", "es": "Mín.", "ja": "最小", "pt": "Mín.", "it": "Min", "ru": "Мин.", "ko": "최소"},
	"相对": {"en": "Relative", "fr": "Relatif", "de": "Relativ", "es": "Relativo", "ja": "相対", "pt": "Relativo", "it": "Relativo", "ru": "Относительный", "ko": "상대"},
	"归一化": {"en": "Normalized", "fr": "Normalisé", "de": "Normalisiert", "es": "Normalizado", "ja": "正規化", "pt": "Normalizado", "it": "Normalizzato", "ru": "Нормализованный", "ko": "정규화"},
	"概率密度": {"en": "Probability Density", "fr": "Densité de probabilité", "de": "Wahrscheinlichkeitsdichte", "es": "Densidad de probabilidad", "ja": "確率密度", "pt": "Densidade de probabilidade", "it": "Densità di probabilità", "ru": "Плотность вероятности", "ko": "확률밀도"},
	"屈服强度": {"en": "Yield Strength", "fr": "Limite d'élasticité", "de": "Streckgrenze", "es": "Límite elástico", "ja": "降伏強度", "pt": "Limite de escoamento", "it": "Carico di snervamento", "ru": "Предел текучести", "ko": "항복강도"},
	"声压级": {"en": "Sound Pressure Level", "fr": "Niveau de pression acoustique", "de": "Schalldruckpegel", "es": "Nivel de presión sonora", "ja": "音圧レベル", "pt": "Nível de pressão sonora", "it": "Livello di pressione sonora", "ru": "Уровень звукового давления", "ko": "음압레벨"},
	"波长": {"en": "Wavelength", "fr": "Longueur d'onde", "de": "Wellenlänge", "es": "Longitud de onda", "ja": "波長", "pt": "Comprimento de onda", "it": "Lunghezza d'onda", "ru": "Длина волны", "ko": "파장"},
	"振幅": {"en": "Amplitude", "fr": "Amplitude", "de": "Amplitude", "es": "Amplitud", "ja": "振幅", "pt": "Amplitude", "it": "Ampiezza", "ru": "Амплитуда", "ko": "진폭"},
	"信号": {"en": "Signal", "fr": "Signal", "de": "Signal", "es": "Señal", "ja": "信号", "pt": "Sinal", "it": "Segnale", "ru": "Сигнал", "ko": "신호"},
	"状态": {"en": "State", "fr": "État", "de": "Zustand", "es": "Estado", "ja": "状態", "pt": "Estado", "it": "Stato", "ru": "Состояние", "ko": "상태"},
	"玩家": {"en": "Player", "fr": "Joueur", "de": "Spieler", "es": "Jugador", "ja": "プレイヤー", "pt": "Jogador", "it": "Giocatore", "ru": "Игрок", "ko": "플레이어"},
	"物种": {"en": "Species", "fr": "Espèce", "de": "Art", "es": "Especie", "ja": "種", "pt": "Espécie", "it": "Specie", "ru": "Вид", "ko": "종"},
	"城市": {"en": "City", "fr": "Ville", "de": "Stadt", "es": "Ciudad", "ja": "都市", "pt": "Cidade", "it": "Città", "ru": "Город", "ko": "도시"},
	"用户": {"en": "User", "fr": "Utilisateur", "de": "Nutzer", "es": "Usuario", "ja": "ユーザー", "pt": "Usuário", "it": "Utente", "ru": "Пользователь", "ko": "사용자"},
	"策略": {"en": "Strategy", "fr": "Stratégie", "de": "Strategie", "es": "Estrategia", "ja": "戦略", "pt": "Estratégia", "it": "Strategia", "ru": "Стратегия", "ko": "전략"},
	"曲线": {"en": "Curve", "fr": "Courbe", "de": "Kurve", "es": "Curva", "ja": "曲線", "pt": "Curva", "it": "Curva", "ru": "Кривая", "ko": "곡선"},
	"包络": {"en": "Envelope", "fr": "Enveloppe", "de": "Einhüllende", "es": "Envolvente", "ja": "包絡線", "pt": "Envoltória", "it": "Inviluppo", "ru": "Огибающая", "ko": "포락선"},
	"轨道": {"en": "Orbit", "fr": "Orbite", "de": "Umlaufbahn", "es": "Órbita", "ja": "軌道", "pt": "Órbita", "it": "Orbita", "ru": "Орбита", "ko": "궤도"},
	"路径": {"en": "Path", "fr": "Chemin", "de": "Pfad", "es": "Camino", "ja": "経路", "pt": "Caminho", "it": "Percorso", "ru": "Путь", "ko": "경로"},
	"长度": {"en": "Length", "fr": "Longueur", "de": "Länge", "es": "Longitud", "ja": "長さ", "pt": "Comprimento", "it": "Lunghezza", "ru": "Длина", "ko": "길이"},
	"高度": {"en": "Altitude", "fr": "Altitude", "de": "Höhe", "es": "Altitud", "ja": "高度", "pt": "Altitude", "it": "Altitudine", "ru": "Высота", "ko": "고도"},
	"面积": {"en": "Area", "fr": "Surface", "de": "Fläche", "es": "Área", "ja": "面積", "pt": "Área", "it": "Area", "ru": "Площадь", "ko": "면적"},
	"体积": {"en": "Volume", "fr": "Volume", "de": "Volumen", "es": "Volumen", "ja": "体積", "pt": "Volume", "it": "Volume", "ru": "Объём", "ko": "부피"},
	"质量": {"en": "Mass", "fr": "Masse", "de": "Masse", "es": "Masa", "ja": "質量", "pt": "Massa", "it": "Massa", "ru": "Масса", "ko": "질량"},
	"浓度": {"en": "Concentration", "fr": "Concentration", "de": "Konzentration", "es": "Concentración", "ja": "濃度", "pt": "Concentração", "it": "Concentrazione", "ru": "Концентрация", "ko": "농도"},
	"压强": {"en": "Pressure", "fr": "Pression", "de": "Druck", "es": "Presión", "ja": "圧力", "pt": "Pressão", "it": "Pressione", "ru": "Давление", "ko": "압력"},
	"熵": {"en": "Entropy", "fr": "Entropie", "de": "Entropie", "es": "Entropía", "ja": "エントロピー", "pt": "Entropia", "it": "Entropia", "ru": "Энтропия", "ko": "엔트로피"},
	"辐射": {"en": "Radiation", "fr": "Rayonnement", "de": "Strahlung", "es": "Radiación", "ja": "放射", "pt": "Radiação", "it": "Radiazione", "ru": "Излучение", "ko": "복사"},
	"散射": {"en": "Scattering", "fr": "Diffusion", "de": "Streuung", "es": "Dispersión", "ja": "散乱", "pt": "Espalhamento", "it": "Scattering", "ru": "Рассеяние", "ko": "산란"},
	"反射": {"en": "Reflection", "fr": "Réflexion", "de": "Reflexion", "es": "Reflexión", "ja": "反射", "pt": "Reflexão", "it": "Riflessione", "ru": "Отражение", "ko": "반사"},
	"折射": {"en": "Refraction", "fr": "Réfraction", "de": "Brechung", "es": "Refracción", "ja": "屈折", "pt": "Refração", "it": "Rifrazione", "ru": "Преломление", "ko": "굴절"},
	"衍射": {"en": "Diffraction", "fr": "Diffraction", "de": "Beugung", "es": "Difracción", "ja": "回折", "pt": "Difração", "it": "Diffrazione", "ru": "Дифракция", "ko": "회절"},
	"干涉": {"en": "Interference", "fr": "Interférence", "de": "Interferenz", "es": "Interferencia", "ja": "干渉", "pt": "Interferência", "it": "Interferenza", "ru": "Интерференция", "ko": "간섭"},
	"偏振": {"en": "Polarization", "fr": "Polarisation", "de": "Polarisation", "es": "Polarización", "ja": "偏光", "pt": "Polarização", "it": "Polarizzazione", "ru": "Поляризация", "ko": "편광"},
	"磁场": {"en": "Magnetic Field", "fr": "Champ magnétique", "de": "Magnetfeld", "es": "Campo magnético", "ja": "磁場", "pt": "Campo magnético", "it": "Campo magnetico", "ru": "Магнитное поле", "ko": "자기장"},
	"电场": {"en": "Electric Field", "fr": "Champ électrique", "de": "Elektrisches Feld", "es": "Campo eléctrico", "ja": "電場", "pt": "Campo elétrico", "it": "Campo elettrico", "ru": "Электрическое поле", "ko": "전기장"},
	"电势": {"en": "Potential", "fr": "Potentiel", "de": "Potenzial", "es": "Potencial", "ja": "電位", "pt": "Potencial", "it": "Potenziale", "ru": "Потенциал", "ko": "전위"},
	"电容": {"en": "Capacitance", "fr": "Capacité", "de": "Kapazität", "es": "Capacitancia", "ja": "静電容量", "pt": "Capacitância", "it": "Capacità", "ru": "Ёмкость", "ko": "정전용량"},
	"电阻": {"en": "Resistance", "fr": "Résistance", "de": "Widerstand", "es": "Resistencia", "ja": "抵抗", "pt": "Resistência", "it": "Resistenza", "ru": "Сопротивление", "ko": "저항"},
	"电荷": {"en": "Charge", "fr": "Charge", "de": "Ladung", "es": "Carga", "ja": "電荷", "pt": "Carga", "it": "Carica", "ru": "Заряд", "ko": "전하"},
	"晶粒": {"en": "Grain", "fr": "Grain", "de": "Korn", "es": "Grano", "ja": "結晶粒", "pt": "Grão", "it": "Grano", "ru": "Зерно", "ko": "결정립"},
	"蠕变": {"en": "Creep", "fr": "Fluage", "de": "Kriechen", "es": "Fluencia", "ja": "クリープ", "pt": "Fluência", "it": "Creep", "ru": "Ползучесть", "ko": "크리프"},
	"疲劳": {"en": "Fatigue", "fr": "Fatigue", "de": "Ermüdung", "es": "Fatiga", "ja": "疲労", "pt": "Fadiga", "it": "Fatica", "ru": "Усталость", "ko": "피로"},
	"模量": {"en": "Modulus", "fr": "Module", "de": "Modul", "es": "Módulo", "ja": "弾性率", "pt": "Módulo", "it": "Modulo", "ru": "Модуль", "ko": "계수"},
	"刚度": {"en": "Stiffness", "fr": "Rigidité", "de": "Steifigkeit", "es": "Rigidez", "ja": "剛性", "pt": "Rigidez", "it": "Rigidezza", "ru": "Жёсткость", "ko": "강성"},
	"挠度": {"en": "Deflection", "fr": "Flèche", "de": "Durchbiegung", "es": "Deflexión", "ja": "たわみ", "pt": "Deflexão", "it": "Flessione", "ru": "Прогиб", "ko": "처짐"},
	"载荷": {"en": "Load", "fr": "Charge", "de": "Last", "es": "Carga", "ja": "荷重", "pt": "Carga", "it": "Carico", "ru": "Нагрузка", "ko": "하중"},
	"推力": {"en": "Thrust", "fr": "Poussée", "de": "Schub", "es": "Empuje", "ja": "推力", "pt": "Empuxo", "it": "Spinta", "ru": "Тяга", "ko": "추력"},
	"升力": {"en": "Lift", "fr": "Portance", "de": "Auftrieb", "es": "Sustentación", "ja": "揚力", "pt": "Sustentação", "it": "Portanza", "ru": "Подъёмная сила", "ko": "양력"},
	"阻力": {"en": "Drag", "fr": "Traînée", "de": "Widerstand", "es": "Arrastre", "ja": "抗力", "pt": "Arrasto", "it": "Resistenza", "ru": "Сопротивление", "ko": "항력"},
	"雷诺数": {"en": "Reynolds Number", "fr": "Nombre de Reynolds", "de": "Reynolds-Zahl", "es": "Número de Reynolds", "ja": "レイノルズ数", "pt": "Número de Reynolds", "it": "Numero di Reynolds", "ru": "Число Рейнольдса", "ko": "레이놀즈 수"},
	"马赫数": {"en": "Mach Number", "fr": "Nombre de Mach", "de": "Mach-Zahl", "es": "Número de Mach", "ja": "マッハ数", "pt": "Número de Mach", "it": "Numero di Mach", "ru": "Число Маха", "ko": "마하수"},
	"汇率": {"en": "Exchange Rate", "fr": "Taux de change", "de": "Wechselkurs", "es": "Tipo de cambio", "ja": "為替レート", "pt": "Taxa de câmbio", "it": "Tasso di cambio", "ru": "Обменный курс", "ko": "환율"},
	"通胀率": {"en": "Inflation Rate", "fr": "Taux d'inflation", "de": "Inflationsrate", "es": "Tasa de inflación", "ja": "インフレ率", "pt": "Taxa de inflação", "it": "Tasso di inflazione", "ru": "Уровень инфляции", "ko": "인플레이션율"},
	"失业率": {"en": "Unemployment Rate", "fr": "Taux de chômage", "de": "Arbeitslosenquote", "es": "Tasa de desempleo", "ja": "失業率", "pt": "Taxa de desemprego", "it": "Tasso di disoccupazione", "ru": "Уровень безработицы", "ko": "실업률"},
	"期权": {"en": "Option", "fr": "Option", "de": "Option", "es": "Opción", "ja": "オプション", "pt": "Opção", "it": "Opzione", "ru": "Опцион", "ko": "옵션"},
	"债券": {"en": "Bond", "fr": "Obligation", "de": "Anleihe", "es": "Bono", "ja": "債券", "pt": "Título", "it": "Obbligazione", "ru": "Облигация", "ko": "채권"},
	"股价": {"en": "Stock Price", "fr": "Cours de l'action", "de": "Aktienkurs", "es": "Precio de la acción", "ja": "株価", "pt": "Preço da ação", "it": "Prezzo dell'azione", "ru": "Цена акции", "ko": "주가"},
	"利润": {"en": "Profit", "fr": "Profit", "de": "Gewinn", "es": "Beneficio", "ja": "利益", "pt": "Lucro", "it": "Profitto", "ru": "Прибыль", "ko": "이익"},
	"出价": {"en": "Bid", "fr": "Offre", "de": "Gebot", "es": "Oferta", "ja": "入札", "pt": "Lance", "it": "Offerta", "ru": "Ставка", "ko": "입찰가"},
	"阈值": {"en": "Threshold", "fr": "Seuil", "de": "Schwelle", "es": "Umbral", "ja": "閾値", "pt": "Limiar", "it": "Soglia", "ru": "Порог", "ko": "임계값"},
	"均衡": {"en": "Equilibrium", "fr": "Équilibre", "de": "Gleichgewicht", "es": "Equilibrio", "ja": "均衡", "pt": "Equilíbrio", "it": "Equilibrio", "ru": "Равновесие", "ko": "균형"},
	"边际": {"en": "Marginal", "fr": "Marginal", "de": "Grenz-", "es": "Marginal", "ja": "限界", "pt": "Marginal", "it": "Marginale", "ru": "Предельный", "ko": "한계"},
	"弹性": {"en": "Elasticity", "fr": "Élasticité", "de": "Elastizität", "es": "Elasticidad", "ja": "弾力性", "pt": "Elasticidade", "it": "Elasticità", "ru": "Эластичность", "ko": "탄력성"},
	"期望": {"en": "Expected", "fr": "Espérance", "de": "Erwartung", "es": "Esperanza", "ja": "期待", "pt": "Esperado", "it": "Atteso", "ru": "Ожидание", "ko": "기대"},
	"方差": {"en": "Variance", "fr": "Variance", "de": "Varianz", "es": "Varianza", "ja": "分散", "pt": "Variância", "it": "Varianza", "ru": "Дисперсия", "ko": "분산"},
	"标准差": {"en": "Std Dev", "fr": "Écart type", "de": "Standardabweichung", "es": "Desviación estándar", "ja": "標準偏差", "pt": "Desvio padrão", "it": "Deviazione standard", "ru": "Среднеквадратичное отклонение", "ko": "표준편차"},
	"置信区间": {"en": "Confidence Interval", "fr": "Intervalle de confiance", "de": "Konfidenzintervall", "es": "Intervalo de confianza", "ja": "信頼区間", "pt": "Intervalo de confiança", "it": "Intervallo di confidenza", "ru": "Доверительный интервал", "ko": "신뢰구간"},
	"自由度": {"en": "Degrees of Freedom", "fr": "Degrés de liberté", "de": "Freiheitsgrade", "es": "Grados de libertad", "ja": "自由度", "pt": "Graus de liberdade", "it": "Gradi di libertà", "ru": "Степени свободы", "ko": "자유도"},
	"相关性": {"en": "Correlation", "fr": "Corrélation", "de": "Korrelation", "es": "Correlación", "ja": "相関", "pt": "Correlação", "it": "Correlazione", "ru": "Корреляция", "ko": "상관관계"},
	"噪声": {"en": "Noise", "fr": "Bruit", "de": "Rauschen", "es": "Ruido", "ja": "ノイズ", "pt": "Ruído", "it": "Rumore", "ru": "Шум", "ko": "잡음"},
	"信噪比": {"en": "SNR", "fr": "SNR", "de": "SNR", "es": "SNR", "ja": "SN比", "pt": "SNR", "it": "SNR", "ru": "С/Ш", "ko": "SNR"},
	"系数": {"en": "Coefficient", "fr": "Coefficient", "de": "Koeffizient", "es": "Coeficiente", "ja": "係数", "pt": "Coeficiente", "it": "Coefficiente", "ru": "Коэффициент", "ko": "계수"},
	"指数": {"en": "Index", "fr": "Indice", "de": "Index", "es": "Índice", "ja": "指数", "pt": "Índice", "it": "Indice", "ru": "Индекс", "ko": "지수"},
	"比率": {"en": "Ratio", "fr": "Rapport", "de": "Verhältnis", "es": "Relación", "ja": "比率", "pt": "Razão", "it": "Rapporto", "ru": "Соотношение", "ko": "비율"},
	"水平": {"en": "Level", "fr": "Niveau", "de": "Niveau", "es": "Nivel", "ja": "水準", "pt": "Nível", "it": "Livello", "ru": "Уровень", "ko": "수준"},
	"周期": {"en": "Period", "fr": "Période", "de": "Periode", "es": "Período", "ja": "周期", "pt": "Período", "it": "Periodo", "ru": "Период", "ko": "주기"},
	"偏差": {"en": "Deviation", "fr": "Écart", "de": "Abweichung", "es": "Desviación", "ja": "偏差", "pt": "Desvio", "it": "Deviazione", "ru": "Отклонение", "ko": "편차"},
	"误差": {"en": "Error", "fr": "Erreur", "de": "Fehler", "es": "Error", "ja": "誤差", "pt": "Erro", "it": "Errore", "ru": "Ошибка", "ko": "오차"},
	"估计": {"en": "Estimate", "fr": "Estimation", "de": "Schätzung", "es": "Estimación", "ja": "推定", "pt": "Estimativa", "it": "Stima", "ru": "Оценка", "ko": "추정"},
	"观测": {"en": "Observed", "fr": "Observé", "de": "Beobachtet", "es": "Observado", "ja": "観測", "pt": "Observado", "it": "Osservato", "ru": "Наблюдаемый", "ko": "관측"},
	"理论": {"en": "Theoretical", "fr": "Théorique", "de": "Theoretisch", "es": "Teórico", "ja": "理論", "pt": "Teórico", "it": "Teorico", "ru": "Теоретический", "ko": "이론"},
	"模拟": {"en": "Simulated", "fr": "Simulé", "de": "Simuliert", "es": "Simulado", "ja": "シミュレーション", "pt": "Simulado", "it": "Simulato", "ru": "Модельный", "ko": "시뮬레이션"},
	"真实": {"en": "True", "fr": "Réel", "de": "Wahr", "es": "Real", "ja": "真", "pt": "Real", "it": "Reale", "ru": "Истинный", "ko": "실제"},
	"样本": {"en": "Sample", "fr": "Échantillon", "de": "Stichprobe", "es": "Muestra", "ja": "標本", "pt": "Amostra", "it": "Campione", "ru": "Выборка", "ko": "표본"},
	"均值": {"en": "Mean", "fr": "Moyenne", "de": "Mittelwert", "es": "Media", "ja": "平均", "pt": "Média", "it": "Media", "ru": "Среднее", "ko": "평균"},
	"分布": {"en": "Distribution", "fr": "Distribution", "de": "Verteilung", "es": "Distribución", "ja": "分布", "pt": "Distribuição", "it": "Distribuzione", "ru": "Распределение", "ko": "분포"},
	"累计": {"en": "Cumulative", "fr": "Cumulé", "de": "Kumulativ", "es": "Acumulado", "ja": "累積", "pt": "Acumulado", "it": "Cumulativo", "ru": "Накопленный", "ko": "누적"},
	"增长率": {"en": "Growth Rate", "fr": "Taux de croissance", "de": "Wachstumsrate", "es": "Tasa de crecimiento", "ja": "成長率", "pt": "Taxa de crescimento", "it": "Tasso di crescita", "ru": "Темп роста", "ko": "성장률"},
	"迁移": {"en": "Migration", "fr": "Migration", "de": "Migration", "es": "Migración", "ja": "移住", "pt": "Migração", "it": "Migrazione", "ru": "Миграция", "ko": "이동"},
	"人口": {"en": "Population", "fr": "Population", "de": "Bevölkerung", "es": "Población", "ja": "人口", "pt": "População", "it": "Popolazione", "ru": "Население", "ko": "인구"},
	"感染者": {"en": "Infected", "fr": "Infectés", "de": "Infizierte", "es": "Infectados", "ja": "感染者", "pt": "Infectados", "it": "Infetti", "ru": "Заражённые", "ko": "감염자"},
	"易感者": {"en": "Susceptible", "fr": "Susceptibles", "de": "Empfängliche", "es": "Susceptibles", "ja": "感受性者", "pt": "Suscetíveis", "it": "Suscettibili", "ru": "Восприимчивые", "ko": "감수성자"},
	"康复者": {"en": "Recovered", "fr": "Guéris", "de": "Genesene", "es": "Recuperados", "ja": "回復者", "pt": "Recuperados", "it": "Guariti", "ru": "Выздоровевшие", "ko": "회복자"},
	"粒子": {"en": "Particle", "fr": "Particule", "de": "Teilchen", "es": "Partícula", "ja": "粒子", "pt": "Partícula", "it": "Particella", "ru": "Частица", "ko": "입자"},
	"光子": {"en": "Photon", "fr": "Photon", "de": "Photon", "es": "Fotón", "ja": "光子", "pt": "Fóton", "it": "Fotone", "ru": "Фотон", "ko": "광자"},
	"电子": {"en": "Electron", "fr": "Électron", "de": "Elektron", "es": "Electrón", "ja": "電子", "pt": "Elétron", "it": "Elettrone", "ru": "Электрон", "ko": "전자"},
	"动量": {"en": "Momentum", "fr": "Quantité de mouvement", "de": "Impuls", "es": "Momento", "ja": "運動量", "pt": "Momento", "it": "Quantità di moto", "ru": "Импульс", "ko": "운동량"},
	"动能": {"en": "Kinetic Energy", "fr": "Énergie cinétique", "de": "Kinetische Energie", "es": "Energía cinética", "ja": "運動エネルギー", "pt": "Energia cinética", "it": "Energia cinetica", "ru": "Кинетическая энергия", "ko": "운동에너지"},
	"势能": {"en": "Potential Energy", "fr": "Énergie potentielle", "de": "Potenzielle Energie", "es": "Energía potencial", "ja": "位置エネルギー", "pt": "Energia potencial", "it": "Energia potenziale", "ru": "Потенциальная энергия", "ko": "위치에너지"},
	"速度增量": {"en": "Δv", "fr": "Δv", "de": "Δv", "es": "Δv", "ja": "速度増分", "pt": "Δv", "it": "Δv", "ru": "Δv", "ko": "속도증분"},
	"贡献": {"en": "Contribution", "fr": "Contribution", "de": "Beitrag", "es": "Contribución", "ja": "寄与", "pt": "Contribuição", "it": "Contributo", "ru": "Вклад", "ko": "기여"},
	"份额": {"en": "Share", "fr": "Part", "de": "Anteil", "es": "Participación", "ja": "シェア", "pt": "Participação", "it": "Quota", "ru": "Доля", "ko": "몫"},
	"率": {"en": "Rate", "fr": "Taux", "de": "Rate", "es": "Tasa", "ja": "率", "pt": "Taxa", "it": "Tasso", "ru": "Ставка", "ko": "률"},
	"实部和虚部": {"en": "Real & Imaginary Parts", "fr": "Parties réelle et imaginaire", "de": "Real- und Imaginärteil", "es": "Partes real e imaginaria", "ja": "実部と虚部", "pt": "Partes real e imaginária", "it": "Parti reale e immaginaria", "ru": "Действительная и мнимая части", "ko": "실수부와 허수부"},
	"实部": {"en": "Real Part", "fr": "Partie réelle", "de": "Realteil", "es": "Parte real", "ja": "実部", "pt": "Parte real", "it": "Parte reale", "ru": "Действительная часть", "ko": "실수부"},
	"虚部": {"en": "Imaginary Part", "fr": "Partie imaginaire", "de": "Imaginärteil", "es": "Parte imaginaria", "ja": "虚部", "pt": "Parte imaginária", "it": "Parte immaginaria", "ru": "Мнимая часть", "ko": "허수부"},
	"幅值": {"en": "Magnitude", "fr": "Amplitude", "de": "Amplitude", "es": "Amplitud", "ja": "振幅", "pt": "Amplitude", "it": "Ampiezza", "ru": "Амплитуда", "ko": "크기"},
	"相位": {"en": "Phase", "fr": "Phase", "de": "Phase", "es": "Fase", "ja": "位相", "pt": "Fase", "it": "Fase", "ru": "Фаза", "ko": "위상"},


}
const MODEL_NAMES := {
	"gmat_orbit": {"en": "Debris Orbit", "fr": "Orbite de débris", "de": "Trümmerorbit", "es": "Órbita de desechos", "ja": "デブリ軌道", "pt": "Órbita de detritos", "it": "Orbita di detriti", "ru": "Орбита обломков", "ko": "우주쓰레기 궤도"},
	"nrlmsis": {"en": "Atmosphere Density", "fr": "Densité atmosphérique", "de": "Atmosphärendichte", "es": "Densidad atmosférica", "ja": "大気密度", "pt": "Densidade atmosférica", "it": "Densità atmosferica", "ru": "Плотность атмосферы", "ko": "대기 밀도"},
	"drag": {"en": "Atmospheric Drag", "fr": "Traînée atmosphérique", "de": "Atmosphärischer Widerstand", "es": "Arrastre atmosférico", "ja": "大気抵抗", "pt": "Arrasto atmosférico", "it": "Resistenza atmosferica", "ru": "Атмосферное сопротивление", "ko": "대기 항력"},
	"hohmann_transfer": {"en": "Hohmann Transfer", "fr": "Transfert de Hohmann", "de": "Hohmann-Transfer", "es": "Transferencia de Hohmann", "ja": "ホーマン遷移", "pt": "Transferência de Hohmann", "it": "Trasferimento di Hohmann", "ru": "Переход Гомана", "ko": "호만 전이"},
	"rocket_equation": {"en": "Rocket Equation", "fr": "Équation de Tsiolkovski", "de": "Raketengleichung", "es": "Ecuación del cohete", "ja": "ロケット方程式", "pt": "Equação do foguete", "it": "Equazione del razzo", "ru": "Уравнение Циолковского", "ko": "로켓 방정식"},
	"entry_heating": {"en": "Reentry Heating", "fr": "Échauffement de rentrée", "de": "Wiedereintrittserhitzung", "es": "Calentamiento de reentrada", "ja": "再突入加熱", "pt": "Aquecimento de reentrada", "it": "Riscaldamento di rientro", "ru": "Нагрев при входе", "ko": "재진입 가열"},
	"climate_balance": {"en": "Radiative Balance", "fr": "Bilan radiatif", "de": "Strahlungsbilanz", "es": "Balance radiativo", "ja": "放射平衡", "pt": "Balanço radiativo", "it": "Bilancio radiativo", "ru": "Радиационный баланс", "ko": "복사 평형"},
	"greenhouse_forcing": {"en": "Greenhouse Forcing", "fr": "Forçage à effet de serre", "de": "Treibhausantrieb", "es": "Forzamiento invernadero", "ja": "温室効果", "pt": "Forçamento de efeito estufa", "it": "Forzante serra", "ru": "Парниковый эффект", "ko": "온실 효과"},
	"cloud_albedo": {"en": "Cloud Albedo", "fr": "Albédo des nuages", "de": "Wolkenalbedo", "es": "Albedo de nubes", "ja": "雲アルベド", "pt": "Albedo de nuvens", "it": "Albedo delle nubi", "ru": "Альбедо облаков", "ko": "구름 알베도"},
	"enso_recharge": {"en": "ENSO Recharge", "fr": "Recharge ENSO", "de": "ENSO-Recharge", "es": "Recarga ENSO", "ja": "ENSOリチャージ", "pt": "Recarga ENSO", "it": "Ricarica ENSO", "ru": "ЭНСО", "ko": "엘니뇨(ENSO)"},
	"cyclone_mpi": {"en": "Cyclone Max Intensity", "fr": "Intensité max du cyclone", "de": "Max. Zyklonintensität", "es": "Intensidad máxima de ciclón", "ja": "台風最大強度", "pt": "Intensidade máx. de ciclone", "it": "Intensità max del ciclone", "ru": "Макс. интенсивность циклона", "ko": "태풍 최대 강도"},
	"sea_level_rise": {"en": "Sea Level Rise", "fr": "Montée du niveau de la mer", "de": "Meeresspiegelanstieg", "es": "Aumento del nivel del mar", "ja": "海面上昇", "pt": "Subida do nível do mar", "it": "Innalzamento del mare", "ru": "Повышение уровня моря", "ko": "해수면 상승"},
	"ecosystem_logistic": {"en": "Population Growth", "fr": "Croissance de population", "de": "Populationswachstum", "es": "Crecimiento poblacional", "ja": "個体群成長", "pt": "Crescimento populacional", "it": "Crescita di popolazione", "ru": "Рост популяции", "ko": "개체군 성장"},
	"lotka_volterra": {"en": "Predator-Prey", "fr": "Prédateur-proie", "de": "Räuber-Beute", "es": "Depredador-presa", "ja": "捕食者-被食者", "pt": "Predador-presa", "it": "Predatore-preda", "ru": "Хищник-жертва", "ko": "포식자-피식자"},
	"competition_two": {"en": "Interspecific Competition", "fr": "Compétition interspécifique", "de": "Zwischenartliche Konkurrenz", "es": "Competencia interespecífica", "ja": "種間競争", "pt": "Competição interespecífica", "it": "Competizione interspecifica", "ru": "Межвидовая конкуренция", "ko": "종간 경쟁"},
	"sir_epidemic": {"en": "SIR Epidemic", "fr": "Épidémie SIR", "de": "SIR-Epidemie", "es": "Epidemia SIR", "ja": "SIR感染症", "pt": "Epidemia SIR", "it": "Epidemia SIR", "ru": "SIR-эпидемия", "ko": "SIR 전염병"},
	"trophic_pyramid": {"en": "Trophic Pyramid", "fr": "Pyramide trophique", "de": "Trophische Pyramide", "es": "Pirámide trófica", "ja": "栄養ピラミッド", "pt": "Pirâmide trófica", "it": "Piramide trofica", "ru": "Трофическая пирамида", "ko": "영양 피라미드"},
	"fluid_pipe": {"en": "Pipe Flow", "fr": "Écoulement en conduite", "de": "Rohrströmung", "es": "Flujo en tubería", "ja": "管内流れ", "pt": "Escoamento em tubo", "it": "Flusso in condotta", "ru": "Течение в трубе", "ko": "관로 유동"},
	"reynolds_number": {"en": "Reynolds Number", "fr": "Nombre de Reynolds", "de": "Reynolds-Zahl", "es": "Número de Reynolds", "ja": "レイノルズ数", "pt": "Número de Reynolds", "it": "Numero di Reynolds", "ru": "Число Рейнольдса", "ko": "레이놀즈 수"},
	"bernoulli_flow": {"en": "Bernoulli Equation", "fr": "Équation de Bernoulli", "de": "Bernoulli-Gleichung", "es": "Ecuación de Bernoulli", "ja": "ベルヌーイの式", "pt": "Equação de Bernoulli", "it": "Equazione di Bernoulli", "ru": "Уравнение Бернулли", "ko": "베르누이 방정식"},
	"boundary_layer": {"en": "Boundary Layer", "fr": "Couche limite", "de": "Grenzschicht", "es": "Capa límite", "ja": "境界層", "pt": "Camada limite", "it": "Strato limite", "ru": "Пограничный слой", "ko": "경계층"},
	"darcy_friction": {"en": "Darcy Friction Loss", "fr": "Perte de charge de Darcy", "de": "Darcy-Reibungsverlust", "es": "Pérdida por fricción de Darcy", "ja": "ダルシー摩擦損失", "pt": "Perda por atrito de Darcy", "it": "Perdita di carico di Darcy", "ru": "Потери Дарси", "ko": "달시 마찰 손실"},
	"cylinder_drag": {"en": "Cylinder Drag", "fr": "Traînée de cylindre", "de": "Zylinderumströmung", "es": "Arrastre de cilindro", "ja": "円柱周り流れ", "pt": "Arrasto de cilindro", "it": "Resistenza del cilindro", "ru": "Обтекание цилиндра", "ko": "원주 항력"},
	"aero_liftdrag": {"en": "Airfoil Lift & Drag", "fr": "Portance et traînée", "de": "Profil Auftrieb/Widerstand", "es": "Sustentación y arrastre", "ja": "翼型揚抗", "pt": "Sustentação e arrasto", "it": "Portanza e resistenza", "ru": "Подъём и сопротивление", "ko": "익형 양항력"},
	"isa_atmosphere": {"en": "Standard Atmosphere", "fr": "Atmosphère standard", "de": "Standardatmosphäre", "es": "Atmósfera estándar", "ja": "標準大気", "pt": "Atmosfera padrão", "it": "Atmosfera standard", "ru": "Стандартная атмосфера", "ko": "표준 대기"},
	"induced_drag": {"en": "Induced Drag", "fr": "Traînée induite", "de": "Induzierter Widerstand", "es": "Arrastre inducido", "ja": "誘導抗力", "pt": "Arrasto induzido", "it": "Resistenza indotta", "ru": "Индуктивное сопротивление", "ko": "유도 항력"},
	"mach_number": {"en": "Mach Number", "fr": "Nombre de Mach", "de": "Mach-Zahl", "es": "Número de Mach", "ja": "マッハ数", "pt": "Número de Mach", "it": "Numero di Mach", "ru": "Число Маха", "ko": "마하수"},
	"circuit_rc": {"en": "RC Circuit", "fr": "Circuit RC", "de": "RC-Glied", "es": "Circuito RC", "ja": "RC回路", "pt": "Circuito RC", "it": "Circuito RC", "ru": "RC-цепь", "ko": "RC 회로"},
	"rl_charge": {"en": "RL Circuit", "fr": "Circuit RL", "de": "RL-Glied", "es": "Circuito RL", "ja": "RL回路", "pt": "Circuito RL", "it": "Circuito RL", "ru": "RL-цепь", "ko": "RL 회로"},
	"rlc_oscillation": {"en": "RLC Oscillation", "fr": "Oscillation RLC", "de": "RLC-Schwingkreis", "es": "Oscilación RLC", "ja": "RLC振動", "pt": "Oscilação RLC", "it": "Oscillazione RLC", "ru": "RLC-колебания", "ko": "RLC 진동"},
	"ac_impedance": {"en": "AC Impedance", "fr": "Impédance alternative", "de": "Wechselstromimpedanz", "es": "Impedancia AC", "ja": "交流インピーダンス", "pt": "Impedância CA", "it": "Impedenza AC", "ru": "Импеданс переменного тока", "ko": "교류 임피던스"},
	"lowpass_filter": {"en": "Low-pass Filter", "fr": "Filtre passe-bas", "de": "Tiefpassfilter", "es": "Filtro paso bajo", "ja": "ローパスフィルタ", "pt": "Filtro passa-baixa", "it": "Filtro passa-basso", "ru": "ФНЧ", "ko": "저역통과 필터"},
	"kepler_third_law": {"en": "Kepler Third Law", "fr": "3e loi de Kepler", "de": "3. Keplersches Gesetz", "es": "Tercera ley de Kepler", "ja": "ケプラー第3法則", "pt": "3ª lei de Kepler", "it": "Terza legge di Keplero", "ru": "Третий закон Кеплера", "ko": "케플러 제3법칙"},
	"escape_velocity": {"en": "Escape Velocity", "fr": "Vitesse de libération", "de": "Fluchtgeschwindigkeit", "es": "Velocidad de escape", "ja": "脱出速度", "pt": "Velocidade de escape", "it": "Velocità di fuga", "ru": "Вторая космическая", "ko": "탈출 속도"},
	"hydrological_cycle": {"en": "Hydrological Cycle", "fr": "Cycle hydrologique", "de": "Wasserkreislauf", "es": "Ciclo hidrológico", "ja": "水循環", "pt": "Ciclo hidrológico", "it": "Ciclo idrologico", "ru": "Круговорот воды", "ko": "물 순환"},
	"ocean_acidification": {"en": "Ocean Acidification", "fr": "Acidification des océans", "de": "Ozeanversauerung", "es": "Acidificación oceánica", "ja": "海洋酸性化", "pt": "Acidificação oceânica", "it": "Acidificazione oceanica", "ru": "Закисление океана", "ko": "해양 산성화"},
	"island_biogeography": {"en": "Island Biogeography", "fr": "Biogéographie insulaire", "de": "Inselbiogeographie", "es": "Biogeografía insular", "ja": "島嶼生物地理", "pt": "Biogeografia de ilhas", "it": "Biogeografia insulare", "ru": "Островная биогеография", "ko": "섬 생물지리학"},
	"metapopulation": {"en": "Metapopulation", "fr": "Métapopulation", "de": "Metapopulation", "es": "Metapoblación", "ja": "メタ個体群", "pt": "Metapopulação", "it": "Metapopolazione", "ru": "Метапопуляция", "ko": "메타개체군"},
	"stokes_settling": {"en": "Stokes Settling", "fr": "Sédimentation de Stokes", "de": "Stokes-Sedimentation", "es": "Sedimentación de Stokes", "ja": "ストークス沈降", "pt": "Sedimentação de Stokes", "it": "Sedimentazione di Stokes", "ru": "Осаждение Стокса", "ko": "스토크스 침강"},
	"open_channel_flow": {"en": "Open Channel Flow", "fr": "Écoulement à surface libre", "de": "Gerinneströmung", "es": "Flujo en canal abierto", "ja": "開水路流れ", "pt": "Escoamento em canal aberto", "it": "Flusso a pelo libero", "ru": "Открытое русло", "ko": "개수로 유동"},
	"glide_ratio": {"en": "Glide Ratio", "fr": "Finesse", "de": "Gleitzahl", "es": "Relación de planeo", "ja": "滑空比", "pt": "Razão de planeio", "it": "Efficienza aerodinamica", "ru": "Аэродинамическое качество", "ko": "활공비"},
	"wind_turbine_power": {"en": "Wind Turbine Power", "fr": "Puissance d'éolienne", "de": "Windturbinenleistung", "es": "Potencia de aerogenerador", "ja": "風力タービン出力", "pt": "Potência de turbina eólica", "it": "Potenza eolica", "ru": "Мощность ветряка", "ko": "풍력 터빈 출력"},
	"voltage_divider": {"en": "Voltage Divider", "fr": "Diviseur de tension", "de": "Spannungsteiler", "es": "Divisor de tensión", "ja": "分圧回路", "pt": "Divisor de tensão", "it": "Partitore di tensione", "ru": "Делитель напряжения", "ko": "전압 분배기"},
	"diode_iv": {"en": "Diode I-V Curve", "fr": "Caractéristique diode", "de": "Diodenkennlinie", "es": "Curva I-V del diodo", "ja": "ダイオード特性", "pt": "Curva I-V do diodo", "it": "Caratteristica del diodo", "ru": "ВАХ диода", "ko": "다이오드 특성"},
	"sun_sync_inclination": {"en": "Sun-Sync Inclination", "fr": "Inclinaison héliosynchrone", "de": "Sonnensynchrone Neigung", "es": "Inclinación heliosíncrona", "ja": "太陽同期傾斜角", "pt": "Inclinação heliossíncrona", "it": "Inclinazione eliosincrona", "ru": "Солнечно-синхронное наклонение", "ko": "태양동기 경사각"},
	"coverage_swath": {"en": "Coverage Swath", "fr": "Faisceau de couverture", "de": "Abdeckungsbreite", "es": "Franja de cobertura", "ja": "観測幅", "pt": "Faixa de cobertura", "it": "Fascia di copertura", "ru": "Полоса обзора", "ko": "관측 폭"},
	"deorbit_time": {"en": "Deorbit Time", "fr": "Temps de désorbitation", "de": "Abstiegszeit", "es": "Tiempo de desorbitado", "ja": "軌道減衰時間", "pt": "Tempo de decaimento", "it": "Tempo di deorbita", "ru": "Время схода с орбиты", "ko": "궤도 감쇠 시간"},
	"carbon_cycle_box": {"en": "Carbon Cycle Box", "fr": "Boîte du cycle du carbone", "de": "Kohlenstoffkreislauf-Box", "es": "Caja del ciclo del carbono", "ja": "炭素循環ボックス", "pt": "Caixa do ciclo do carbono", "it": "Scatola del ciclo del carbonio", "ru": "Бокс углеродного цикла", "ko": "탄소 순환 박스"},
	"ice_albedo_feedback": {"en": "Ice-Albedo Feedback", "fr": "Rétroaction albédo-glace", "de": "Eis-Albedo-Rückkopplung", "es": "Retroalimentación hielo-albedo", "ja": "氷アルベドフィードバック", "pt": "Retroação gelo-albedo", "it": "Retroazione ghiaccio-albedo", "ru": "Лёд-альбедо обратная связь", "ko": "얼음 알베도 피드백"},
	"urban_heat_island": {"en": "Urban Heat Island", "fr": "Îlot de chaleur urbain", "de": "Städtische Wärmeinsel", "es": "Isla de calor urbana", "ja": "ヒートアイランド", "pt": "Ilha de calor urbana", "it": "Isola di calore urbana", "ru": "Городской остров тепла", "ko": "도시 열섬"},
	"allee_effect": {"en": "Allee Effect", "fr": "Effet Allee", "de": "Allee-Effekt", "es": "Efecto Allee", "ja": "アリー効果", "pt": "Efeito Allee", "it": "Effetto Allee", "ru": "Эффект Олли", "ko": "알리 효과"},
	"food_chain_3": {"en": "Three-Level Food Chain", "fr": "Chaîne à 3 niveaux", "de": "Nahrungskette 3 Ebenen", "es": "Cadena de 3 niveles", "ja": "3栄養段階食物連鎖", "pt": "Cadeia de 3 níveis", "it": "Catena a 3 livelli", "ru": "Цепь из 3 уровней", "ko": "3단계 먹이사슬"},
	"shannon_index": {"en": "Shannon Index", "fr": "Indice de Shannon", "de": "Shannon-Index", "es": "Índice de Shannon", "ja": "シャノン指数", "pt": "Índice de Shannon", "it": "Indice di Shannon", "ru": "Индекс Шеннона", "ko": "섀넌 다양성 지수"},
	"couette_flow": {"en": "Couette Flow", "fr": "Écoulement de Couette", "de": "Couette-Strömung", "es": "Flujo de Couette", "ja": "クエット流れ", "pt": "Escoamento de Couette", "it": "Flusso di Couette", "ru": "Течение Куэтта", "ko": "쿠에트 유동"},
	"hydraulic_jump": {"en": "Hydraulic Jump", "fr": "Ressaut hydraulique", "de": "Wechselsprung", "es": "Salto hidráulico", "ja": "跳水", "pt": "Ressalto hidráulico", "it": "Salto idraulico", "ru": "Гидравлический прыжок", "ko": "도수"},
	"porous_media": {"en": "Porous Media Flow", "fr": "Milieu poreux", "de": "Poröse Medien", "es": "Flujo en medios porosos", "ja": "多孔質流れ", "pt": "Meios porosos", "it": "Mezzi porosi", "ru": "Течение в пористой среде", "ko": "다공성 매질 유동"},
	"stall_speed": {"en": "Stall Speed", "fr": "Vitesse de décrochage", "de": "Überziehgeschwindigkeit", "es": "Velocidad de pérdida", "ja": "失速速度", "pt": "Velocidade de estol", "it": "Velocità di stallo", "ru": "Скорость сваливания", "ko": "실속 속도"},
	"propeller_thrust": {"en": "Propeller Thrust", "fr": "Poussée d'hélice", "de": "Propellerschub", "es": "Empuje de hélice", "ja": "プロペラ推力", "pt": "Empuxo de hélice", "it": "Spinta dell'elica", "ru": "Тяга винта", "ko": "프로펠러 추력"},
	"parachute_descent": {"en": "Parachute Descent", "fr": "Descente en parachute", "de": "Fallschirmabstieg", "es": "Descenso en paracaídas", "ja": "パラシュート降下", "pt": "Descida de paraquedas", "it": "Discesa col paracadute", "ru": "Спуск на парашюте", "ko": "낙하산 하강"},
	"pitot_static": {"en": "Pitot-Static Airspeed", "fr": "Vitesse Pitot", "de": "Staudruck-Geschwindigkeit", "es": "Velocidad Pitot", "ja": "ピトー管対気速度", "pt": "Velocidade Pitot", "it": "Velocità Pitot", "ru": "Скорость по Пито", "ko": "피토관 속도"},
	"wheatstone_bridge": {"en": "Wheatstone Bridge", "fr": "Pont de Wheatstone", "de": "Wheatstone-Brücke", "es": "Puente de Wheatstone", "ja": "ホイートストンブリッジ", "pt": "Ponte de Wheatstone", "it": "Ponte di Wheatstone", "ru": "Мост Уитстона", "ko": "휘트스톤 브리지"},
	"opamp_gain": {"en": "Op-Amp Gain", "fr": "Gain d'AOP", "de": "OP-Verstärkung", "es": "Ganancia de operacional", "ja": "オペアンプ利得", "pt": "Ganho de amp-op", "it": "Guadagno op-amp", "ru": "Усиление ОУ", "ko": "연산증폭기 이득"},
	"transformer": {"en": "Ideal Transformer", "fr": "Transformateur idéal", "de": "Idealer Transformator", "es": "Transformador ideal", "ja": "理想変圧器", "pt": "Transformador ideal", "it": "Trasformatore ideale", "ru": "Идеальный трансформатор", "ko": "이상 변압기"},
	"species_competition": {"en": "Species Competition", "fr": "Compétition d'espèces", "de": "Artenkonkurrenz", "es": "Competencia de especies", "ja": "種競争", "pt": "Competição de espécies", "it": "Competizione di specie", "ru": "Конкуренция видов", "ko": "종 경쟁"},
	"ideal_gas_law": {"en": "Ideal Gas Law", "fr": "Loi des gaz parfaits", "de": "Ideales Gasgesetz", "es": "Ley de los gases ideales", "ja": "理想気体の法則", "pt": "Lei dos gases ideais", "it": "Legge dei gas ideali", "ru": "Закон идеального газа", "ko": "이상기체 법칙"},
	"carnot_efficiency": {"en": "Carnot Efficiency", "fr": "Rendement de Carnot", "de": "Carnot-Wirkungsgrad", "es": "Rendimiento de Carnot", "ja": "カルノー効率", "pt": "Eficiência de Carnot", "it": "Rendimento di Carnot", "ru": "КПД Карно", "ko": "카르노 효율"},
	"otto_cycle": {"en": "Otto Cycle", "fr": "Cycle d'Otto", "de": "Otto-Zyklus", "es": "Ciclo Otto", "ja": "オットーサイクル", "pt": "Ciclo Otto", "it": "Ciclo Otto", "ru": "Цикл Отто", "ko": "오토 사이클"},
	"rankine_efficiency": {"en": "Rankine Cycle", "fr": "Cycle de Rankine", "de": "Rankine-Zyklus", "es": "Ciclo Rankine", "ja": "ランキンサイクル", "pt": "Ciclo Rankine", "it": "Ciclo Rankine", "ru": "Цикл Ренкина", "ko": "랭킨 사이클"},
	"heat_conduction": {"en": "Fourier Conduction", "fr": "Conduction de Fourier", "de": "Wärmeleitung", "es": "Conducción de Fourier", "ja": "フーリエ熱伝導", "pt": "Condução de Fourier", "it": "Conduzione di Fourier", "ru": "Теплопроводность Фурье", "ko": "푸리에 열전도"},
	"newton_cooling": {"en": "Newton Cooling Law", "fr": "Loi de refroidissement de Newton", "de": "Newtons Abkühlungsgesetz", "es": "Ley de enfriamiento de Newton", "ja": "ニュートンの冷却法則", "pt": "Lei do resfriamento de Newton", "it": "Legge di raffreddamento di Newton", "ru": "Закон охлаждения Ньютона", "ko": "뉴턴 냉각 법칙"},
	"stefan_boltzmann": {"en": "Stefan-Boltzmann Radiation", "fr": "Rayonnement de Stefan-Boltzmann", "de": "Stefan-Boltzmann-Strahlung", "es": "Radiación de Stefan-Boltzmann", "ja": "シュテファン・ボルツマン放射", "pt": "Radiação de Stefan-Boltzmann", "it": "Radiazione di Stefan-Boltzmann", "ru": "Излучение Стефана-Больцмана", "ko": "슈테판-볼츠만 복사"},
	"entropy_change": {"en": "Entropy Change", "fr": "Variation d'entropie", "de": "Entropieänderung", "es": "Cambio de entropía", "ja": "エントロピー変化", "pt": "Variação de entropia", "it": "Variazione di entropia", "ru": "Изменение энтропии", "ko": "엔트로피 변화"},
	"clausius_clapeyron": {"en": "Clausius-Clapeyron", "fr": "Clausius-Clapeyron", "de": "Clausius-Clapeyron", "es": "Clausius-Clapeyron", "ja": "クラウジウス-クラペイロン", "pt": "Clausius-Clapeyron", "it": "Clausius-Clapeyron", "ru": "Клаузиуса-Клапейрона", "ko": "클라우지우스-클라페이롱"},
	"adiabatic_process": {"en": "Adiabatic Process", "fr": "Processus adiabatique", "de": "Adiabatischer Prozess", "es": "Proceso adiabático", "ja": "断熱過程", "pt": "Processo adiabático", "it": "Processo adiabatico", "ru": "Адиабатический процесс", "ko": "단열 과정"},
	"van_der_waals": {"en": "Van der Waals Equation", "fr": "Équation de Van der Waals", "de": "Van-der-Waals-Gleichung", "es": "Ecuación de Van der Waals", "ja": "ファンデルワールス式", "pt": "Equação de Van der Waals", "it": "Equazione di Van der Waals", "ru": "Уравнение Ван-дер-Ваальса", "ko": "반데르발스 방정식"},
	"thermal_expansion": {"en": "Thermal Expansion", "fr": "Dilatation thermique", "de": "Wärmeausdehnung", "es": "Dilatación térmica", "ja": "熱膨張", "pt": "Dilatação térmica", "it": "Dilatazione termica", "ru": "Тепловое расширение", "ko": "열팽창"},
	"heat_exchanger_ntu": {"en": "Heat Exchanger NTU", "fr": "Échangeur NTU", "de": "Wärmetauscher NTU", "es": "Intercambiador NTU", "ja": "熱交換器NTU", "pt": "Trocador NTU", "it": "Scambiatore NTU", "ru": "Теплообменник NTU", "ko": "열교환기 NTU"},
	"exergy_efficiency": {"en": "Exergy Loss", "fr": "Perte d'exergie", "de": "Exergieverlust", "es": "Pérdida de exergía", "ja": "エクセルギー損失", "pt": "Perda de exergia", "it": "Perdita di exergia", "ru": "Потери эксергии", "ko": "엑서지 손실"},
	"thermal_resistance": {"en": "Thermal Resistance", "fr": "Résistance thermique", "de": "Wärmewiderstand", "es": "Resistencia térmica", "ja": "熱抵抗", "pt": "Resistência térmica", "it": "Resistenza termica", "ru": "Термосопротивление", "ko": "열저항"},
	"binomial_distribution": {"en": "Binomial Distribution", "fr": "Loi binomiale", "de": "Binomialverteilung", "es": "Distribución binomial", "ja": "二項分布", "pt": "Distribuição binomial", "it": "Distribuzione binomiale", "ru": "Биномиальное распределение", "ko": "이항 분포"},
	"poisson_distribution": {"en": "Poisson Distribution", "fr": "Loi de Poisson", "de": "Poisson-Verteilung", "es": "Distribución de Poisson", "ja": "ポアソン分布", "pt": "Distribuição de Poisson", "it": "Distribuzione di Poisson", "ru": "Распределение Пуассона", "ko": "푸아송 분포"},
	"normal_distribution": {"en": "Normal Distribution", "fr": "Loi normale", "de": "Normalverteilung", "es": "Distribución normal", "ja": "正規分布", "pt": "Distribuição normal", "it": "Distribuzione normale", "ru": "Нормальное распределение", "ko": "정규 분포"},
	"exponential_distribution": {"en": "Exponential Distribution", "fr": "Loi exponentielle", "de": "Exponentialverteilung", "es": "Distribución exponencial", "ja": "指数分布", "pt": "Distribuição exponencial", "it": "Distribuzione esponenziale", "ru": "Экспоненциальное распределение", "ko": "지수 분포"},
	"central_limit_theorem": {"en": "Central Limit Theorem", "fr": "Théorème central limite", "de": "Zentraler Grenzwertsatz", "es": "Teorema del límite central", "ja": "中心極限定理", "pt": "Teorema central do limite", "it": "Teorema del limite centrale", "ru": "Центральная предельная теорема", "ko": "중심극한정리"},
	"law_of_large_numbers": {"en": "Law of Large Numbers", "fr": "Loi des grands nombres", "de": "Gesetz der großen Zahlen", "es": "Ley de los grandes números", "ja": "大数の法則", "pt": "Lei dos grandes números", "it": "Legge dei grandi numeri", "ru": "Закон больших чисел", "ko": "큰 수의 법칙"},
	"confidence_interval": {"en": "Confidence Interval", "fr": "Intervalle de confiance", "de": "Konfidenzintervall", "es": "Intervalo de confianza", "ja": "信頼区間", "pt": "Intervalo de confiança", "it": "Intervallo di confidenza", "ru": "Доверительный интервал", "ko": "신뢰구간"},
	"hypothesis_test": {"en": "Hypothesis Test", "fr": "Test d'hypothèse", "de": "Hypothesentest", "es": "Prueba de hipótesis", "ja": "仮説検定", "pt": "Teste de hipótese", "it": "Test di ipotesi", "ru": "Проверка гипотез", "ko": "가설 검정"},
	"monte_carlo_pi": {"en": "Monte Carlo Pi", "fr": "Pi de Monte-Carlo", "de": "Monte-Carlo-Pi", "es": "Pi de Monte Carlo", "ja": "モンテカルロπ", "pt": "Pi de Monte Carlo", "it": "Pi di Monte Carlo", "ru": "Число π Монте-Карло", "ko": "몬테카를로 π"},
	"linear_regression": {"en": "Linear Regression", "fr": "Régression linéaire", "de": "Lineare Regression", "es": "Regresión lineal", "ja": "線形回帰", "pt": "Regressão linear", "it": "Regressione lineare", "ru": "Линейная регрессия", "ko": "선형 회귀"},
	"correlation_coefficient": {"en": "Pearson Correlation", "fr": "Corrélation de Pearson", "de": "Pearson-Korrelation", "es": "Correlación de Pearson", "ja": "ピアソン相関", "pt": "Correlação de Pearson", "it": "Correlazione di Pearson", "ru": "Корреляция Пирсона", "ko": "피어슨 상관계수"},
	"chi_square_pdf": {"en": "Chi-Square Distribution", "fr": "Loi du khi-deux", "de": "Chi-Quadrat-Verteilung", "es": "Distribución chi-cuadrado", "ja": "カイ二乗分布", "pt": "Distribuição qui-quadrado", "it": "Distribuzione chi-quadro", "ru": "Распределение хи-квадрат", "ko": "카이제곱 분포"},
	"t_distribution": {"en": "t-Distribution", "fr": "Loi de Student", "de": "t-Verteilung", "es": "Distribución t", "ja": "t分布", "pt": "Distribuição t", "it": "Distribuzione t", "ru": "t-распределение", "ko": "t 분포"},
	"bayes_theorem": {"en": "Bayes Theorem", "fr": "Théorème de Bayes", "de": "Satz von Bayes", "es": "Teorema de Bayes", "ja": "ベイズの定理", "pt": "Teorema de Bayes", "it": "Teorema di Bayes", "ru": "Теорема Байеса", "ko": "베이즈 정리"},
	"random_walk": {"en": "Random Walk", "fr": "Marche aléatoire", "de": "Zufallsbewegung", "es": "Camino aleatorio", "ja": "ランダムウォーク", "pt": "Passeio aleatório", "it": "Cammino casuale", "ru": "Случайное блуждание", "ko": "랜덤 워크"},
	"erdos_renyi_giant": {"en": "Giant Component", "fr": "Composante géante", "de": "Riesenkomponente", "es": "Componente gigante", "ja": "巨大成分", "pt": "Componente gigante", "it": "Componente gigante", "ru": "Гигантская компонента", "ko": "거대 연결요소"},
	"watts_strogatz": {"en": "Small-World Network", "fr": "Réseau petit-monde", "de": "Kleine-Welt-Netz", "es": "Red de mundo pequeño", "ja": "スモールワールド", "pt": "Rede de mundo pequeno", "it": "Rete small-world", "ru": "Сеть малого мира", "ko": "작은세상 네트워크"},
	"barabasi_scale_free": {"en": "Scale-Free Network", "fr": "Réseau sans échelle", "de": "Skalenfreies Netz", "es": "Red libre de escala", "ja": "スケールフリー", "pt": "Rede livre de escala", "it": "Rete scale-free", "ru": "Безмасштабная сеть", "ko": "척도 없는 네트워크"},
	"hub_growth": {"en": "Hub Growth", "fr": "Croissance des hubs", "de": "Hub-Wachstum", "es": "Crecimiento de hubs", "ja": "ハブ成長", "pt": "Crescimento de hubs", "it": "Crescita degli hub", "ru": "Рост хабов", "ko": "허브 성장"},
	"erdos_renyi_connectivity": {"en": "Connectivity Transition", "fr": "Transition de connectivité", "de": "Konnektivitätsübergang", "es": "Transición de conectividad", "ja": "連結相転移", "pt": "Transição de conectividade", "it": "Transizione di connettività", "ru": "Переход связности", "ko": "연결성 상전이"},
	"sir_on_network": {"en": "SIR on Network", "fr": "SIR sur réseau", "de": "SIR im Netzwerk", "es": "SIR en red", "ja": "ネットワークSIR", "pt": "SIR em rede", "it": "SIR su rete", "ru": "SIR на сети", "ko": "네트워크 SIR"},
	"network_diameter": {"en": "Network Diameter", "fr": "Diamètre du réseau", "de": "Netzdurchmesser", "es": "Diámetro de la red", "ja": "ネットワーク直径", "pt": "Diâmetro da rede", "it": "Diametro della rete", "ru": "Диаметр сети", "ko": "네트워크 직경"},
	"clustering_coefficient": {"en": "Clustering Coefficient", "fr": "Coefficient de clustering", "de": "Clusterkoeffizient", "es": "Coeficiente de agrupamiento", "ja": "クラスタ係数", "pt": "Coeficiente de agrupamento", "it": "Coefficiente di clustering", "ru": "Коэффициент кластеризации", "ko": "군집 계수"},
	"small_world_path": {"en": "Small-World Path", "fr": "Chemin petit-monde", "de": "Kleine-Welt-Pfad", "es": "Camino de mundo pequeño", "ja": "スモールワールド経路", "pt": "Caminho de mundo pequeno", "it": "Percorso small-world", "ru": "Путь малого мира", "ko": "작은세상 경로"},
	"percolation_transition": {"en": "Percolation Transition", "fr": "Transition de percolation", "de": "Perkolationsübergang", "es": "Transición de percolación", "ja": "パーコレーション転移", "pt": "Transição de percolação", "it": "Transizione di percolazione", "ru": "Переход перколяции", "ko": "퍼콜레이션 상전이"},
	"centrality_measures": {"en": "Centrality Measures", "fr": "Mesures de centralité", "de": "Zentralitätsmaße", "es": "Medidas de centralidad", "ja": "中心性指標", "pt": "Medidas de centralidade", "it": "Misure di centralità", "ru": "Меры центральности", "ko": "중심성 지표"},
	"community_modularity": {"en": "Community Modularity", "fr": "Modularité communautaire", "de": "Modularität", "es": "Modularidad comunitaria", "ja": "コミュニティモジュラリティ", "pt": "Modularidade comunitária", "it": "Modularità comunitaria", "ru": "Модулярность сообществ", "ko": "커뮤니티 모듈성"},
	"network_robustness": {"en": "Network Robustness", "fr": "Robustesse du réseau", "de": "Netzwerkrobustheit", "es": "Robustez de la red", "ja": "ネットワーク頑健性", "pt": "Robustez da rede", "it": "Robustezza della rete", "ru": "Устойчивость сети", "ko": "네트워크 견고성"},
	"six_degrees": {"en": "Six Degrees", "fr": "Six degrés", "de": "Sechs Grade", "es": "Seis grados", "ja": "六次の隔たり", "pt": "Seis graus", "it": "Sei gradi", "ru": "Шесть рукопожатий", "ko": "여섯 다리"},
	"erdos_renyi_degree": {"en": "Poisson Degree", "fr": "Degré de Poisson", "de": "Poisson-Grad", "es": "Grado de Poisson", "ja": "ポアソン次数分布", "pt": "Grau de Poisson", "it": "Grado di Poisson", "ru": "Пуассоновская степень", "ko": "푸아송 차수 분포"},
	"linear_programming": {"en": "Linear Programming", "fr": "Programmation linéaire", "de": "Lineare Optimierung", "es": "Programación lineal", "ja": "線形計画法", "pt": "Programação linear", "it": "Programmazione lineare", "ru": "Линейное программирование", "ko": "선형 계획법"},
	"transportation_problem": {"en": "Transportation Problem", "fr": "Problème de transport", "de": "Transportproblem", "es": "Problema de transporte", "ja": "輸送問題", "pt": "Problema de transporte", "it": "Problema di trasporto", "ru": "Транспортная задача", "ko": "수송 문제"},
	"assignment_problem": {"en": "Assignment Problem", "fr": "Problème d'affectation", "de": "Zuordnungsproblem", "es": "Problema de asignación", "ja": "割当問題", "pt": "Problema de atribuição", "it": "Problema di assegnazione", "ru": "Задача о назначениях", "ko": "할당 문제"},
	"queueing_mm1": {"en": "M/M/1 Queue", "fr": "File M/M/1", "de": "M/M/1-Warteschlange", "es": "Cola M/M/1", "ja": "M/M/1待ち行列", "pt": "Fila M/M/1", "it": "Coda M/M/1", "ru": "Очередь M/M/1", "ko": "M/M/1 대기행렬"},
	"queueing_mmc": {"en": "M/M/c Queue", "fr": "File M/M/c", "de": "M/M/c-Warteschlange", "es": "Cola M/M/c", "ja": "M/M/c待ち行列", "pt": "Fila M/M/c", "it": "Coda M/M/c", "ru": "Очередь M/M/c", "ko": "M/M/c 대기행렬"},
	"inventory_eoq": {"en": "EOQ Inventory", "fr": "Quantité économique", "de": "EOQ-Bestellmenge", "es": "Lote económico", "ja": "経済的発注量", "pt": "Lote econômico", "it": "Lotto economico", "ru": "EOQ", "ko": "경제적 주문량"},
	"newsvendor": {"en": "Newsvendor Model", "fr": "Modèle du vendeur de journaux", "de": "Zeitungsjungen-Modell", "es": "Modelo del vendedor", "ja": "新聞売り子モデル", "pt": "Modelo do jornaleiro", "it": "Modello dell'edicolante", "ru": "Модель газетчика", "ko": "신문팔이 모델"},
	"shortest_path": {"en": "Shortest Path", "fr": "Plus court chemin", "de": "Kürzester Pfad", "es": "Camino más corto", "ja": "最短経路", "pt": "Caminho mais curto", "it": "Cammino minimo", "ru": "Кратчайший путь", "ko": "최단 경로"},
	"knapsack": {"en": "Knapsack Problem", "fr": "Problème du sac à dos", "de": "Rucksackproblem", "es": "Problema de la mochila", "ja": "ナップサック問題", "pt": "Problema da mochila", "it": "Problema dello zaino", "ru": "Задача о рюкзаке", "ko": "배낭 문제"},
	"traveling_salesman": {"en": "Traveling Salesman", "fr": "Voyageur de commerce", "de": "Handlungsreisendenproblem", "es": "Viajante de comercio", "ja": "巡回セールスマン", "pt": "Caixeiro-viajante", "it": "Commesso viaggiatore", "ru": "Задача коммивояжёра", "ko": "외판원 문제"},
	"critical_path": {"en": "Critical Path Method", "fr": "Chemin critique", "de": "Kritischer Pfad", "es": "Ruta crítica", "ja": "クリティカルパス", "pt": "Caminho crítico", "it": "Cammino critico", "ru": "Критический путь", "ko": "주경로법"},
	"decision_tree": {"en": "Decision Tree", "fr": "Arbre de décision", "de": "Entscheidungsbaum", "es": "Árbol de decisión", "ja": "決定木", "pt": "Árvore de decisão", "it": "Albero decisionale", "ru": "Дерево решений", "ko": "의사결정나무"},
	"markov_chain": {"en": "Markov Chain", "fr": "Chaîne de Markov", "de": "Markow-Kette", "es": "Cadena de Markov", "ja": "マルコフ連鎖", "pt": "Cadeia de Markov", "it": "Catena di Markov", "ru": "Цепь Маркова", "ko": "마르코프 연쇄"},
	"forecasting_moving_avg": {"en": "Moving Average Forecast", "fr": "Moyenne mobile", "de": "Gleitender Mittelwert", "es": "Media móvil", "ja": "移動平均予測", "pt": "Média móvel", "it": "Media mobile", "ru": "Скользящее среднее", "ko": "이동평균 예측"},
	"game_saddle": {"en": "Zero-Sum Game", "fr": "Jeu à somme nulle", "de": "Nullsummenspiel", "es": "Juego de suma cero", "ja": "ゼロ和ゲーム", "pt": "Jogo de soma zero", "it": "Gioco a somma zero", "ru": "Игра с нулевой суммой", "ko": "제로섬 게임"},
	"reaction_rate_first": {"en": "First-Order Kinetics", "fr": "Cinétique d'ordre 1", "de": "Kinetik 1. Ordnung", "es": "Cinética de primer orden", "ja": "一次反応速度論", "pt": "Cinética de 1ª ordem", "it": "Cinetica del primo ordine", "ru": "Кинетика 1-го порядка", "ko": "1차 반응 동역학"},
	"reaction_rate_second": {"en": "Second-Order Kinetics", "fr": "Cinétique d'ordre 2", "de": "Kinetik 2. Ordnung", "es": "Cinética de segundo orden", "ja": "二次反応速度論", "pt": "Cinética de 2ª ordem", "it": "Cinetica del secondo ordine", "ru": "Кинетика 2-го порядка", "ko": "2차 반응 동역학"},
	"arrhenius": {"en": "Arrhenius Equation", "fr": "Équation d'Arrhenius", "de": "Arrhenius-Gleichung", "es": "Ecuación de Arrhenius", "ja": "アレニウスの式", "pt": "Equação de Arrhenius", "it": "Equazione di Arrhenius", "ru": "Уравнение Аррениуса", "ko": "아레니우스 방정식"},
	"equilibrium_constant": {"en": "Equilibrium Constant", "fr": "Constante d'équilibre", "de": "Gleichgewichtskonstante", "es": "Constante de equilibrio", "ja": "平衡定数", "pt": "Constante de equilíbrio", "it": "Costante di equilibrio", "ru": "Константа равновесия", "ko": "평형 상수"},
	"ph_calculation": {"en": "pH Calculation", "fr": "Calcul du pH", "de": "pH-Berechnung", "es": "Cálculo de pH", "ja": "pH計算", "pt": "Cálculo de pH", "it": "Calcolo del pH", "ru": "Расчёт pH", "ko": "pH 계산"},
	"acid_base_titration": {"en": "Acid-Base Titration", "fr": "Titrage acido-basique", "de": "Säure-Base-Titration", "es": "Valoración ácido-base", "ja": "酸塩基滴定", "pt": "Titulação ácido-base", "it": "Titolazione acido-base", "ru": "Кислотно-основное титрование", "ko": "산염기 적정"},
	"buffer_capacity": {"en": "Buffer Capacity", "fr": "Pouvoir tampon", "de": "Pufferkapazität", "es": "Capacidad amortiguadora", "ja": "緩衝能", "pt": "Capacidade tampão", "it": "Capacità tampone", "ru": "Буферная ёмкость", "ko": "완충 용량"},
	"solubility_product": {"en": "Solubility Product", "fr": "Produit de solubilité", "de": "Löslichkeitsprodukt", "es": "Producto de solubilidad", "ja": "溶解度積", "pt": "Produto de solubilidade", "it": "Prodotto di solubilità", "ru": "Произведение растворимости", "ko": "용해도곱"},
	"partial_pressure": {"en": "Dalton Partial Pressure", "fr": "Pression partielle de Dalton", "de": "Dalton-Partialdruck", "es": "Presión parcial de Dalton", "ja": "ドルトン分圧の法則", "pt": "Pressão parcial de Dalton", "it": "Pressione parziale di Dalton", "ru": "Закон парциальных давлений", "ko": "돌턴 분압 법칙"},
	"lechatelier_equilibrium": {"en": "Le Chatelier Equilibrium", "fr": "Équilibre de Le Chatelier", "de": "Le-Chatelier-Gleichgewicht", "es": "Equilibrio de Le Chatelier", "ja": "ルシャトリエ平衡", "pt": "Equilíbrio de Le Chatelier", "it": "Equilibrio di Le Chatelier", "ru": "Равновесие Ле Шателье", "ko": "르샤틀리에 평형"},
	"electrolysis_faraday": {"en": "Faraday Electrolysis", "fr": "Électrolyse de Faraday", "de": "Faraday-Elektrolyse", "es": "Electrólisis de Faraday", "ja": "ファラデー電気分解", "pt": "Eletrólise de Faraday", "it": "Elettrolisi di Faraday", "ru": "Электролиз Фарадея", "ko": "패러데이 전기분해"},
	"nernst_equation": {"en": "Nernst Equation", "fr": "Équation de Nernst", "de": "Nernst-Gleichung", "es": "Ecuación de Nernst", "ja": "ネルンストの式", "pt": "Equação de Nernst", "it": "Equazione di Nernst", "ru": "Уравнение Нернста", "ko": "네른스트 방정식"},
	"michaelis_menten": {"en": "Michaelis-Menten", "fr": "Michaelis-Menten", "de": "Michaelis-Menten", "es": "Michaelis-Menten", "ja": "ミカエリス・メンテン", "pt": "Michaelis-Menten", "it": "Michaelis-Menten", "ru": "Михаэлиса-Ментен", "ko": "미카엘리스-멘텐"},
	"radioactive_decay": {"en": "Radioactive Decay", "fr": "Décroissance radioactive", "de": "Radioaktiver Zerfall", "es": "Desintegración radiactiva", "ja": "放射性崩壊", "pt": "Decaimento radioativo", "it": "Decadimento radioattivo", "ru": "Радиоактивный распад", "ko": "방사성 붕괴"},
	"combustion_enthalpy": {"en": "Combustion Enthalpy", "fr": "Enthalpie de combustion", "de": "Verbrennungsenthalpie", "es": "Entalpía de combustión", "ja": "燃焼エンタルピー", "pt": "Entalpia de combustão", "it": "Entalpia di combustione", "ru": "Энтальпия сгорания", "ko": "연소 엔탈피"},
	"coulomb_law": {"en": "Coulomb Law", "fr": "Loi de Coulomb", "de": "Coulombsches Gesetz", "es": "Ley de Coulomb", "ja": "クーロンの法則", "pt": "Lei de Coulomb", "it": "Legge di Coulomb", "ru": "Закон Кулона", "ko": "쿨롱 법칙"},
	"electric_field_point": {"en": "Point Charge Field", "fr": "Champ d'une charge", "de": "Feld einer Punktladung", "es": "Campo de carga puntual", "ja": "点電荷の電場", "pt": "Campo de carga pontual", "it": "Campo di carica puntiforme", "ru": "Поле точечного заряда", "ko": "점전하 전기장"},
	"electric_potential": {"en": "Electric Potential", "fr": "Potentiel électrique", "de": "Elektrisches Potenzial", "es": "Potencial eléctrico", "ja": "電位", "pt": "Potencial elétrico", "it": "Potenziale elettrico", "ru": "Электрический потенциал", "ko": "전위"},
	"parallel_plate_capacitor": {"en": "Parallel-Plate Capacitor", "fr": "Condensateur plan", "de": "Plattenkondensator", "es": "Condensador de placas", "ja": "平行平板コンデンサ", "pt": "Capacitor de placas", "it": "Condensatore a facce piane", "ru": "Плоский конденсатор", "ko": "평행판 축전기"},
	"capacitor_energy": {"en": "Capacitor Energy", "fr": "Énergie du condensateur", "de": "Kondensatorenergie", "es": "Energía del condensador", "ja": "コンデンサエネルギー", "pt": "Energia do capacitor", "it": "Energia del condensatore", "ru": "Энергия конденсатора", "ko": "축전기 에너지"},
	"resistivity_ohm": {"en": "Resistivity Law", "fr": "Loi de résistivité", "de": "Widerstandsgesetz", "es": "Ley de resistividad", "ja": "抵抗率の法則", "pt": "Lei da resistividade", "it": "Legge di resistività", "ru": "Закон сопротивления", "ko": "저항 법칙"},
	"lorentz_force": {"en": "Lorentz Force", "fr": "Force de Lorentz", "de": "Lorentzkraft", "es": "Fuerza de Lorentz", "ja": "ローレンツ力", "pt": "Força de Lorentz", "it": "Forza di Lorentz", "ru": "Сила Лоренца", "ko": "로렌츠 힘"},
	"biot_savart": {"en": "Biot-Savart Law", "fr": "Loi de Biot-Savart", "de": "Biot-Savart-Gesetz", "es": "Ley de Biot-Savart", "ja": "ビオ・サバールの法則", "pt": "Lei de Biot-Savart", "it": "Legge di Biot-Savart", "ru": "Закон Био-Савара", "ko": "비오-사바르 법칙"},
	"solenoid_field": {"en": "Solenoid Field", "fr": "Champ du solénoïde", "de": "Spulenfeld", "es": "Campo del solenoide", "ja": "ソレノイド磁場", "pt": "Campo do solenoide", "it": "Campo del solenoide", "ru": "Поле соленоида", "ko": "솔레노이드 자기장"},
	"faraday_induction": {"en": "Faraday Induction", "fr": "Induction de Faraday", "de": "Faraday-Induktion", "es": "Inducción de Faraday", "ja": "ファラデー電磁誘導", "pt": "Indução de Faraday", "it": "Induzione di Faraday", "ru": "Электромагнитная индукция", "ko": "패러데이 전자기유도"},
	"skin_effect": {"en": "Skin Effect", "fr": "Effet de peau", "de": "Skin-Effekt", "es": "Efecto pelicular", "ja": "表皮効果", "pt": "Efeito pelicular", "it": "Effetto pelle", "ru": "Скин-эффект", "ko": "표피 효과"},
	"wave_impedance": {"en": "Wave Impedance", "fr": "Impédance d'onde", "de": "Wellenimpedanz", "es": "Impedancia de onda", "ja": "波動インピーダンス", "pt": "Impedância de onda", "it": "Impedenza d'onda", "ru": "Волновое сопротивление", "ko": "파동 임피던스"},
	"transmission_wavelength": {"en": "EM Wavelength", "fr": "Longueur d'onde EM", "de": "EM-Wellenlänge", "es": "Longitud de onda EM", "ja": "電磁波波長", "pt": "Comprimento de onda EM", "it": "Lunghezza d'onda EM", "ru": "Длина волны", "ko": "전자기파 파장"},
	"magnetic_dipole": {"en": "Magnetic Dipole", "fr": "Dipôle magnétique", "de": "Magnetischer Dipol", "es": "Dipolo magnético", "ja": "磁気双極子", "pt": "Dipolo magnético", "it": "Dipolo magnetico", "ru": "Магнитный диполь", "ko": "자기 쌍극자"},
	"hall_effect": {"en": "Hall Effect", "fr": "Effet Hall", "de": "Hall-Effekt", "es": "Efecto Hall", "ja": "ホール効果", "pt": "Efeito Hall", "it": "Effetto Hall", "ru": "Эффект Холла", "ko": "홀 효과"},
	"snell_law": {"en": "Snell Law", "fr": "Loi de Snell", "de": "Snelliussches Gesetz", "es": "Ley de Snell", "ja": "スネルの法則", "pt": "Lei de Snell", "it": "Legge di Snell", "ru": "Закон Снеллиуса", "ko": "스넬 법칙"},
	"critical_angle": {"en": "Critical Angle", "fr": "Angle critique", "de": "Grenzwinkel", "es": "Ángulo crítico", "ja": "臨界角", "pt": "Ângulo crítico", "it": "Angolo critico", "ru": "Критический угол", "ko": "임계각"},
	"lens_equation": {"en": "Thin Lens Equation", "fr": "Équation de la lentille", "de": "Linsengleichung", "es": "Ecuación de la lente", "ja": "薄レンズの式", "pt": "Equação da lente", "it": "Equazione della lente", "ru": "Формула тонкой линзы", "ko": "얇은 렌즈 방정식"},
	"magnification": {"en": "Magnification", "fr": "Grandissement", "de": "Vergrößerung", "es": "Aumento", "ja": "倍率", "pt": "Ampliação", "it": "Ingrandimento", "ru": "Увеличение", "ko": "배율"},
	"thin_film_interference": {"en": "Thin-Film Interference", "fr": "Interférence couches minces", "de": "Dünnschichtinterferenz", "es": "Interferencia de película", "ja": "薄膜干渉", "pt": "Interferência de filme fino", "it": "Interferenza su film sottile", "ru": "Интерференция в плёнках", "ko": "박막 간섭"},
	"single_slit_diffraction": {"en": "Single-Slit Diffraction", "fr": "Diffraction fente simple", "de": "Einzelspaltbeugung", "es": "Difracción de una rendija", "ja": "単スリット回折", "pt": "Difração de fenda única", "it": "Diffrazione da fenditura", "ru": "Дифракция на щели", "ko": "단일 슬릿 회절"},
	"diffraction_grating": {"en": "Diffraction Grating", "fr": "Réseau de diffraction", "de": "Beugungsgitter", "es": "Red de difracción", "ja": "回折格子", "pt": "Rede de difração", "it": "Reticolo di diffrazione", "ru": "Дифракционная решётка", "ko": "회절 격자"},
	"young_double_slit": {"en": "Young Double Slit", "fr": "Fentes de Young", "de": "Youngscher Doppelspalt", "es": "Doble rendija de Young", "ja": "ヤングの二重スリット", "pt": "Fenda dupla de Young", "it": "Doppia fenditura di Young", "ru": "Опыт Юнга", "ko": "영의 이중 슬릿"},
	"brewster_angle": {"en": "Brewster Angle", "fr": "Angle de Brewster", "de": "Brewster-Winkel", "es": "Ángulo de Brewster", "ja": "ブリュースター角", "pt": "Ângulo de Brewster", "it": "Angolo di Brewster", "ru": "Угол Брюстера", "ko": "브루스터 각"},
	"fresnel_reflectance": {"en": "Fresnel Reflectance", "fr": "Réflectance de Fresnel", "de": "Fresnel-Reflexion", "es": "Reflectancia de Fresnel", "ja": "フレネル反射", "pt": "Refletância de Fresnel", "it": "Riflettanza di Fresnel", "ru": "Отражение Френеля", "ko": "프레넬 반사"},
	"optical_fiber_na": {"en": "Fiber NA", "fr": "Ouverture numérique", "de": "Numerische Apertur", "es": "Apertura numérica", "ja": "光ファイバーNA", "pt": "Abertura numérica", "it": "Apertura numerica", "ru": "Числовая апертура", "ko": "광섬유 개구수"},
	"doppler_shift_light": {"en": "Optical Doppler", "fr": "Doppler optique", "de": "Optischer Doppler", "es": "Doppler óptico", "ja": "光のドップラー効果", "pt": "Doppler óptico", "it": "Doppler ottico", "ru": "Оптический Доплер", "ko": "광학 도플러"},
	"planck_curve": {"en": "Planck Blackbody", "fr": "Corps noir de Planck", "de": "Planck-Schwarzkörper", "es": "Cuerpo negro de Planck", "ja": "プランク黒体放射", "pt": "Corpo negro de Planck", "it": "Corpo nero di Planck", "ru": "Излучение чёрного тела", "ko": "플랑크 흑체 복사"},
	"rayleigh_scattering": {"en": "Rayleigh Scattering", "fr": "Diffusion de Rayleigh", "de": "Rayleigh-Streuung", "es": "Dispersión de Rayleigh", "ja": "レイリー散乱", "pt": "Espalhamento de Rayleigh", "it": "Scattering di Rayleigh", "ru": "Рэлеевское рассеяние", "ko": "레일리 산란"},
	"fabry_perot": {"en": "Fabry-Perot", "fr": "Fabry-Perot", "de": "Fabry-Perot", "es": "Fabry-Perot", "ja": "ファブリ・ペロー干渉", "pt": "Fabry-Perot", "it": "Fabry-Perot", "ru": "Фабри-Перо", "ko": "파브리-페로 간섭"},
	"sound_speed": {"en": "Sound Speed", "fr": "Vitesse du son", "de": "Schallgeschwindigkeit", "es": "Velocidad del sonido", "ja": "音速", "pt": "Velocidade do som", "it": "Velocità del suono", "ru": "Скорость звука", "ko": "음속"},
	"doppler_effect": {"en": "Doppler Effect", "fr": "Effet Doppler", "de": "Doppler-Effekt", "es": "Efecto Doppler", "ja": "ドップラー効果", "pt": "Efeito Doppler", "it": "Effetto Doppler", "ru": "Эффект Доплера", "ko": "도플러 효과"},
	"sound_pressure_level": {"en": "SPL Attenuation", "fr": "Atténuation SPL", "de": "Schalldruckpegel", "es": "Atenuación SPL", "ja": "音圧レベル減衰", "pt": "Atenuação SPL", "it": "Attenuazione SPL", "ru": "Затухание звукового давления", "ko": "음압 레벨 감쇠"},
	"standing_wave_tube": {"en": "Open Tube Resonance", "fr": "Tube ouvert", "de": "Offenes Rohr", "es": "Tubo abierto", "ja": "開管共鳴", "pt": "Tubo aberto", "it": "Tubo aperto", "ru": "Открытая труба", "ko": "열린 관 공명"},
	"organ_pipe": {"en": "Closed Pipe", "fr": "Tuyau fermé", "de": "Geschlossenes Rohr", "es": "Tubo cerrado", "ja": "閉管共鳴", "pt": "Tubo fechado", "it": "Tubo chiuso", "ru": "Закрытая труба", "ko": "닫힌 관 공명"},
	"string_frequency": {"en": "String Frequency", "fr": "Fréquence de corde", "de": "Saitenfrequenz", "es": "Frecuencia de cuerda", "ja": "弦の振動数", "pt": "Frequência da corda", "it": "Frequenza della corda", "ru": "Частота струны", "ko": "현 진동수"},
	"wave_intensity": {"en": "Point Source Intensity", "fr": "Intensité d'une source", "de": "Punktquellenintensität", "es": "Intensidad de fuente puntual", "ja": "点音源強度", "pt": "Intensidade de fonte pontual", "it": "Intensità di sorgente puntiforme", "ru": "Интенсивность источника", "ko": "점음원 세기"},
	"acoustic_impedance": {"en": "Acoustic Impedance", "fr": "Impédance acoustique", "de": "Akustische Impedanz", "es": "Impedancia acústica", "ja": "音響インピーダンス", "pt": "Impedância acústica", "it": "Impedenza acustica", "ru": "Акустический импеданс", "ko": "음향 임피던스"},
	"reverberation_time": {"en": "Reverberation Time", "fr": "Temps de réverbération", "de": "Nachhallzeit", "es": "Tiempo de reverberación", "ja": "残響時間", "pt": "Tempo de reverberação", "it": "Tempo di riverbero", "ru": "Время реверберации", "ko": "잔향 시간"},
	"helmholtz_resonator": {"en": "Helmholtz Resonator", "fr": "Résonateur de Helmholtz", "de": "Helmholtz-Resonator", "es": "Resonador de Helmholtz", "ja": "ヘルムホルツ共鳴器", "pt": "Ressonador de Helmholtz", "it": "Risonatore di Helmholtz", "ru": "Резонатор Гельмгольца", "ko": "헬름홀츠 공명기"},
	"beat_frequency": {"en": "Beat Frequency", "fr": "Fréquence de battement", "de": "Schwebungsfrequenz", "es": "Frecuencia de batido", "ja": "うなり周波数", "pt": "Frequência de batimento", "it": "Frequenza di battimento", "ru": "Частота биений", "ko": "맥놀이 주파수"},
	"decibel_addition": {"en": "Decibel Addition", "fr": "Addition de décibels", "de": "Dezibel-Addition", "es": "Suma de decibelios", "ja": "デシベル加算", "pt": "Adição de decibéis", "it": "Somma di decibel", "ru": "Сложение децибел", "ko": "데시벨 합산"},
	"threshold_of_hearing": {"en": "Hearing Threshold", "fr": "Seuil d'audition", "de": "Hörschwelle", "es": "Umbral auditivo", "ja": "最小可聴閾値", "pt": "Limiar auditivo", "it": "Soglia uditiva", "ru": "Порог слышимости", "ko": "가청 한계"},
	"air_attenuation": {"en": "Air Attenuation", "fr": "Atténuation dans l'air", "de": "Luftdämpfung", "es": "Atenuación del aire", "ja": "空気減衰", "pt": "Atenuação do ar", "it": "Attenuazione dell'aria", "ru": "Затухание в воздухе", "ko": "공기 감쇠"},
	"sonar_echo": {"en": "Sonar Ranging", "fr": "Télémétrie sonar", "de": "Sonar-Entfernung", "es": "Sonar", "ja": "ソナー測距", "pt": "Sonar", "it": "Sonar", "ru": "Сонар", "ko": "소나 거리측정"},
	"hooke_law": {"en": "Hooke Law", "fr": "Loi de Hooke", "de": "Hookesches Gesetz", "es": "Ley de Hooke", "ja": "フックの法則", "pt": "Lei de Hooke", "it": "Legge di Hooke", "ru": "Закон Гука", "ko": "훅 법칙"},
	"axial_deformation": {"en": "Axial Deformation", "fr": "Déformation axiale", "de": "Axiale Verformung", "es": "Deformación axial", "ja": "軸方向変形", "pt": "Deformação axial", "it": "Deformazione assiale", "ru": "Осевая деформация", "ko": "축 방향 변형"},
	"beam_bending": {"en": "Beam Bending", "fr": "Flexion de poutre", "de": "Balkenbiegung", "es": "Flexión de viga", "ja": "梁のたわみ", "pt": "Flexão de viga", "it": "Flessione della trave", "ru": "Изгиб балки", "ko": "보 휨"},
	"cantilever_deflection": {"en": "Cantilever Deflection", "fr": "Flèche en console", "de": "Kragbalkendurchbiegung", "es": "Deflexión de voladizo", "ja": "片持ち梁たわみ", "pt": "Deflexão de viga engastada", "it": "Deflessione a mensola", "ru": "Прогиб консоли", "ko": "외팔보 처짐"},
	"buckling_euler": {"en": "Euler Buckling", "fr": "Flambement d'Euler", "de": "Euler-Knicken", "es": "Pandeo de Euler", "ja": "オイラー座屈", "pt": "Flambagem de Euler", "it": "Instabilità di Eulero", "ru": "Продольный изгиб Эйлера", "ko": "오일러 좌굴"},
	"shear_stress": {"en": "Shear Stress", "fr": "Contrainte de cisaillement", "de": "Schubspannung", "es": "Esfuerzo cortante", "ja": "せん断応力", "pt": "Tensão de cisalhamento", "it": "Sforzo di taglio", "ru": "Касательное напряжение", "ko": "전단 응력"},
	"torsion_shaft": {"en": "Shaft Torsion", "fr": "Torsion d'arbre", "de": "Wellentorsion", "es": "Torsión de eje", "ja": "丸軸ねじり", "pt": "Torção de eixo", "it": "Torsione dell'albero", "ru": "Кручение вала", "ko": "원축 비틀림"},
	"bending_stress": {"en": "Bending Stress", "fr": "Contrainte de flexion", "de": "Biegespannung", "es": "Esfuerzo de flexión", "ja": "曲げ応力", "pt": "Tensão de flexão", "it": "Sforzo di flessione", "ru": "Напряжение изгиба", "ko": "굽힘 응력"},
	"mohr_circle": {"en": "Mohr Circle", "fr": "Cercle de Mohr", "de": "Mohrscher Kreis", "es": "Círculo de Mohr", "ja": "モールの応力円", "pt": "Círculo de Mohr", "it": "Cerchio di Mohr", "ru": "Круг Мора", "ko": "모어 원"},
	"pressure_vessel": {"en": "Thin-Wall Vessel", "fr": "Réservoir à paroi mince", "de": "Dünnwandiger Behälter", "es": "Recipiente de pared delgadas", "ja": "薄肉圧力容器", "pt": "Vaso de parede fina", "it": "Recipiente a parete sottile", "ru": "Тонкостенный сосуд", "ko": "얇은 벽 압력용기"},
	"spring_energy": {"en": "Spring Energy", "fr": "Énergie du ressort", "de": "Federenergie", "es": "Energía del resorte", "ja": "ばねエネルギー", "pt": "Energia da mola", "it": "Energia della molla", "ru": "Энергия пружины", "ko": "용수철 에너지"},
	"natural_frequency": {"en": "Natural Frequency", "fr": "Fréquence propre", "de": "Eigenfrequenz", "es": "Frecuencia natural", "ja": "固有振動数", "pt": "Frequência natural", "it": "Frequenza naturale", "ru": "Собственная частота", "ko": "고유 진동수"},
	"thermal_stress": {"en": "Thermal Stress", "fr": "Contrainte thermique", "de": "Wärmespannung", "es": "Esfuerzo térmico", "ja": "熱応力", "pt": "Tensão térmica", "it": "Sforzo termico", "ru": "Температурное напряжение", "ko": "열응력"},
	"fatigue_sn_curve": {"en": "Fatigue S-N Curve", "fr": "Courbe S-N de fatigue", "de": "Wöhlerkurve", "es": "Curva S-N de fatiga", "ja": "疲労S-N曲線", "pt": "Curva S-N de fadiga", "it": "Curva S-N a fatica", "ru": "Кривая усталости S-N", "ko": "피로 S-N 곡선"},
	"von_mises_yield": {"en": "Von Mises Yield", "fr": "Critère de von Mises", "de": "Von-Mises-Fließen", "es": "Criterio de von Mises", "ja": "フォン・ミーゼス降伏", "pt": "Critério de von Mises", "it": "Criterio di von Mises", "ru": "Критерий фон Мизеса", "ko": "폰 미제스 항복"},
	"mixture_density": {"en": "Mixture Density", "fr": "Masse volumique du mélange", "de": "Mischungsdichte", "es": "Densidad de mezcla", "ja": "混合密度", "pt": "Densidade da mistura", "it": "Densità della miscela", "ru": "Плотность смеси", "ko": "혼합물 밀도"},
	"composite_modulus": {"en": "Composite Modulus", "fr": "Module du composite", "de": "Verbundmodul", "es": "Módulo del compuesto", "ja": "複合材弾性率", "pt": "Módulo do compósito", "it": "Modulo del composito", "ru": "Модуль композита", "ko": "복합재 탄성계수"},
	"hall_petch": {"en": "Hall-Petch Effect", "fr": "Effet Hall-Petch", "de": "Hall-Petch-Effekt", "es": "Efecto Hall-Petch", "ja": "ホール-ペッチ効果", "pt": "Efeito Hall-Petch", "it": "Effetto Hall-Petch", "ru": "Эффект Холла-Петча", "ko": "홀-페치 효과"},
	"fick_diffusion": {"en": "Fick Diffusion", "fr": "Diffusion de Fick", "de": "Ficksche Diffusion", "es": "Difusión de Fick", "ja": "フィック拡散", "pt": "Difusão de Fick", "it": "Diffusione di Fick", "ru": "Диффузия Фика", "ko": "픽 확산"},
	"gibbs_phase_rule": {"en": "Gibbs Phase Rule", "fr": "Règle des phases de Gibbs", "de": "Gibbssche Phasenregel", "es": "Regla de fases de Gibbs", "ja": "ギブズの相律", "pt": "Regra das fases de Gibbs", "it": "Regola delle fasi di Gibbs", "ru": "Правило фаз Гиббса", "ko": "깁스 상률"},
	"lever_rule": {"en": "Lever Rule", "fr": "Règle du levier", "de": "Hebelgesetz", "es": "Regla de la palanca", "ja": "てこの法則", "pt": "Regra da alavanca", "it": "Regola della leva", "ru": "Правило рычага", "ko": "지렛대 법칙"},
	"crystal_density": {"en": "Crystal Density", "fr": "Masse volumique du cristal", "de": "Kristalldichte", "es": "Densidad del cristal", "ja": "結晶密度", "pt": "Densidade do cristal", "it": "Densità del cristallo", "ru": "Плотность кристалла", "ko": "결정 밀도"},
	"thermal_diffusivity": {"en": "Thermal Diffusivity", "fr": "Diffusivité thermique", "de": "Temperaturleitfähigkeit", "es": "Difusividad térmica", "ja": "熱拡散率", "pt": "Difusividade térmica", "it": "Diffusività termica", "ru": "Температуропроводность", "ko": "열확산율"},
	"creep_rate": {"en": "Creep Rate", "fr": "Vitesse de fluage", "de": "Kriechrate", "es": "Velocidad de fluencia", "ja": "クリープ速度", "pt": "Taxa de fluência", "it": "Velocità di scorrimento", "ru": "Скорость ползучести", "ko": "크리프 속도"},
	"ductile_brittle": {"en": "Ductile-Brittle Transition", "fr": "Transition ductile-fragile", "de": "Spröd-Duktil-Übergang", "es": "Transición dúctil-frágil", "ja": "延性脆性遷移", "pt": "Transição dúctil-frágil", "it": "Transizione duttile-fragile", "ru": "Хрупко-вязкий переход", "ko": "연성-취성 전이"},
	"oxidation_growth": {"en": "Oxidation Growth", "fr": "Croissance d'oxyde", "de": "Oxidwachstum", "es": "Crecimiento de óxido", "ja": "酸化膜成長", "pt": "Crescimento de óxido", "it": "Crescita dell'ossido", "ru": "Рост оксида", "ko": "산화막 성장"},
	"intrinsic_carrier": {"en": "Intrinsic Carrier", "fr": "Porteurs intrinsèques", "de": "Eigenleitungsträger", "es": "Portador intrínseco", "ja": "真性キャリア濃度", "pt": "Portador intrínseco", "it": "Portatore intrinseco", "ru": "Собственная концентрация", "ko": "진성 캐리어 농도"},
	"avrami_transformation": {"en": "Avrami Transformation", "fr": "Transformation d'Avrami", "de": "Avrami-Umwandlung", "es": "Transformación de Avrami", "ja": "アブラミ変態", "pt": "Transformação de Avrami", "it": "Trasformazione di Avrami", "ru": "Превращение Аврами", "ko": "아브라미 변태"},
	"grain_growth": {"en": "Grain Growth", "fr": "Croissance de grain", "de": "Kornwachstum", "es": "Crecimiento de grano", "ja": "結晶粒成長", "pt": "Crescimento de grão", "it": "Crescita del grano", "ru": "Рост зёрен", "ko": "결정립 성장"},
	"specific_strength": {"en": "Specific Strength", "fr": "Résistance spécifique", "de": "Spezifische Festigkeit", "es": "Resistencia específica", "ja": "比強度", "pt": "Resistência específica", "it": "Resistenza specifica", "ru": "Удельная прочность", "ko": "비강도"},
	"step_response_first": {"en": "First-Order Step", "fr": "Réponse indicielle ordre 1", "de": "Sprungantwort 1. Ordnung", "es": "Respuesta escalón 1er orden", "ja": "一次系ステップ応答", "pt": "Resposta ao degrau 1ª ordem", "it": "Risposta al gradino 1° ordine", "ru": "Переходная 1-го порядка", "ko": "1차 계단 응답"},
	"impulse_response_first": {"en": "First-Order Impulse", "fr": "Réponse impulsionnelle ordre 1", "de": "Impulsantwort 1. Ordnung", "es": "Respuesta impulso 1er orden", "ja": "一次系インパルス応答", "pt": "Resposta ao impulso 1ª ordem", "it": "Risposta all'impulso 1° ordine", "ru": "Импульсная 1-го порядка", "ko": "1차 임펄스 응답"},
	"step_response_second": {"en": "Second-Order Step", "fr": "Réponse indicielle ordre 2", "de": "Sprungantwort 2. Ordnung", "es": "Respuesta escalón 2° orden", "ja": "二次系ステップ応答", "pt": "Resposta ao degrau 2ª ordem", "it": "Risposta al gradino 2° ordine", "ru": "Переходная 2-го порядка", "ko": "2차 계단 응답"},
	"overshoot_vs_damping": {"en": "Overshoot vs Damping", "fr": "Dépassement-amortissement", "de": "Überschwingen-Dämpfung", "es": "Sobrepaso vs amortiguamiento", "ja": "オーバーシュートと減衰", "pt": "Sobressinal vs amortecimento", "it": "Sovraelongazione-smorzamento", "ru": "Перерегулирование-демпфирование", "ko": "오버슈트와 감쇠"},
	"pid_controller": {"en": "PID Controller", "fr": "Régulateur PID", "de": "PID-Regler", "es": "Controlador PID", "ja": "PID制御", "pt": "Controlador PID", "it": "Controllore PID", "ru": "ПИД-регулятор", "ko": "PID 제어"},
	"root_locus": {"en": "Root Locus", "fr": "Lieu des racines", "de": "Wurzelortskurve", "es": "Lugar de las raíces", "ja": "根軌跡", "pt": "Lugar das raízes", "it": "Luogo delle radici", "ru": "Корневой годограф", "ko": "근궤적"},
	"bode_first": {"en": "First-Order Bode", "fr": "Bode ordre 1", "de": "Bode 1. Ordnung", "es": "Bode de primer orden", "ja": "一次系ボード線図", "pt": "Bode de 1ª ordem", "it": "Bode del 1° ordine", "ru": "ЛАФЧХ 1-го порядка", "ko": "1차 보드 선도"},
	"bode_second": {"en": "Second-Order Bode", "fr": "Bode ordre 2", "de": "Bode 2. Ordnung", "es": "Bode de segundo orden", "ja": "二次系ボード線図", "pt": "Bode de 2ª ordem", "it": "Bode del 2° ordine", "ru": "ЛАФЧХ 2-го порядка", "ko": "2차 보드 선도"},
	"nyquist_plot": {"en": "Nyquist Plot", "fr": "Diagramme de Nyquist", "de": "Nyquist-Diagramm", "es": "Diagrama de Nyquist", "ja": "ナイキスト線図", "pt": "Diagrama de Nyquist", "it": "Diagramma di Nyquist", "ru": "Диаграмма Найквиста", "ko": "나이퀴스트 선도"},
	"stability_margin": {"en": "Stability Margin", "fr": "Marge de stabilité", "de": "Stabilitätsreserve", "es": "Margen de estabilidad", "ja": "安定余裕", "pt": "Margem de estabilidade", "it": "Margine di stabilità", "ru": "Запас устойчивости", "ko": "안정 여유"},
	"lead_compensator": {"en": "Lead Compensator", "fr": "Correcteur à avance", "de": "Vorhaltekompensator", "es": "Compensador de adelanto", "ja": "進み補償", "pt": "Compensador de avanço", "it": "Compensatore anticipatore", "ru": "Корректор с опережением", "ko": "앞섬 보상기"},
	"state_space_sim": {"en": "State-Space Sim", "fr": "Simulation d'état", "de": "Zustandsraum-Simulation", "es": "Simulación de estados", "ja": "状態空間シミュレーション", "pt": "Simulação de estado", "it": "Simulazione di stato", "ru": "Моделирование пространства состояний", "ko": "상태공간 시뮬레이션"},
	"lqr_control": {"en": "LQR Control", "fr": "Commande LQR", "de": "LQR-Regelung", "es": "Control LQR", "ja": "LQR制御", "pt": "Controle LQR", "it": "Controllo LQR", "ru": "ЛКР-управление", "ko": "LQR 제어"},
	"observer_estimation": {"en": "Luenberger Observer", "fr": "Observateur de Luenberger", "de": "Luenberger-Beobachter", "es": "Observador de Luenberger", "ja": "ルーエンバーガー観測器", "pt": "Observador de Luenberger", "it": "Osservatore di Luenberger", "ru": "Наблюдатель Люенбергера", "ko": "루엔버거 관측기"},
	"integral_windup": {"en": "Integral Windup", "fr": "Saturation intégrale", "de": "Integral-Windup", "es": "Saturación integral", "ja": "積分ワインドアップ", "pt": "Saturação integral", "it": "Saturazione integrale", "ru": "Интегральное насыщение", "ko": "적분 와인드업"},
	"sine_waveform": {"en": "Sine Waveform", "fr": "Sinusoïde", "de": "Sinuswelle", "es": "Onda sinusoidal", "ja": "正弦波", "pt": "Onda senoidal", "it": "Onda sinusoidale", "ru": "Синусоида", "ko": "정현파"},
	"fourier_square_wave": {"en": "Fourier Square Wave", "fr": "Onde carrée de Fourier", "de": "Fourier-Rechteckwelle", "es": "Onda cuadrada de Fourier", "ja": "フーリエ方形波", "pt": "Onda quadrada de Fourier", "it": "Onda quadra di Fourier", "ru": "Прямоугольная волна Фурье", "ko": "푸리에 구형파"},
	"fft_spectrum": {"en": "FFT Spectrum", "fr": "Spectre FFT", "de": "FFT-Spektrum", "es": "Espectro FFT", "ja": "FFTスペクトル", "pt": "Espectro FFT", "it": "Spettro FFT", "ru": "Спектр БПФ", "ko": "FFT 스펙트럼"},
	"amplitude_modulation": {"en": "AM Modulation", "fr": "Modulation d'amplitude", "de": "Amplitudenmodulation", "es": "Modulación de amplitud", "ja": "振幅変調", "pt": "Modulação de amplitude", "it": "Modulazione di ampiezza", "ru": "Амплитудная модуляция", "ko": "진폭 변조"},
	"frequency_modulation": {"en": "FM Modulation", "fr": "Modulation de fréquence", "de": "Frequenzmodulation", "es": "Modulación de frecuencia", "ja": "周波数変調", "pt": "Modulação de frequência", "it": "Modulazione di frequenza", "ru": "Частотная модуляция", "ko": "주파수 변조"},
	"sampling_theorem": {"en": "Sampling Theorem", "fr": "Théorème d'échantillonnage", "de": "Abtasttheorem", "es": "Teorema de muestreo", "ja": "標本化定理", "pt": "Teorema da amostragem", "it": "Teorema del campionamento", "ru": "Теорема Котельникова", "ko": "표본화 정리"},
	"butterworth_filter": {"en": "Butterworth Filter", "fr": "Filtre de Butterworth", "de": "Butterworth-Filter", "es": "Filtro de Butterworth", "ja": "バターワースフィルタ", "pt": "Filtro de Butterworth", "it": "Filtro di Butterworth", "ru": "Фильтр Баттерворта", "ko": "버터워스 필터"},
	"convolution_demo": {"en": "Convolution", "fr": "Convolution", "de": "Faltung", "es": "Convolución", "ja": "畳み込み", "pt": "Convolução", "it": "Convoluzione", "ru": "Свёртка", "ko": "합성곱"},
	"window_functions": {"en": "Window Functions", "fr": "Fonctions fenêtre", "de": "Fensterfunktionen", "es": "Funciones ventana", "ja": "窓関数", "pt": "Funções janela", "it": "Funzioni finestra", "ru": "Оконные функции", "ko": "윈도우 함수"},
	"cross_correlation": {"en": "Cross-Correlation", "fr": "Corrélation croisée", "de": "Kreuzkorrelation", "es": "Correlación cruzada", "ja": "相互相関", "pt": "Correlação cruzada", "it": "Correlazione incrociata", "ru": "Взаимная корреляция", "ko": "상호상관"},
	"moving_average_fir": {"en": "Moving Average FIR", "fr": "Moyenne mobile FIR", "de": "Gleitender Mittelwert FIR", "es": "Media móvil FIR", "ja": "移動平均FIR", "pt": "Média móvel FIR", "it": "Media mobile FIR", "ru": "Скользящее среднее FIR", "ko": "이동평균 FIR"},
	"short_time_energy": {"en": "Short-Time Energy", "fr": "Énergie à court terme", "de": "Kurzzeitenergie", "es": "Energía de corto plazo", "ja": "短時間エネルギー", "pt": "Energia de curto prazo", "it": "Energia a breve termine", "ru": "Кратковременная энергия", "ko": "단시간 에너지"},
	"noise_filtering": {"en": "Noise Filtering", "fr": "Filtrage du bruit", "de": "Rauschfilterung", "es": "Filtrado de ruido", "ja": "ノイズ除去", "pt": "Filtragem de ruído", "it": "Filtraggio del rumore", "ru": "Фильтрация шума", "ko": "노이즈 필터링"},
	"dft_basics": {"en": "DFT Basics", "fr": "Bases de la DFT", "de": "DFT-Grundlagen", "es": "Fundamentos DFT", "ja": "DFT基礎", "pt": "Noções de DFT", "it": "Basi della DFT", "ru": "Основы ДПФ", "ko": "DFT 기초"},
	"nyquist_alias": {"en": "Nyquist Aliasing", "fr": "Repliement de Nyquist", "de": "Nyquist-Aliasing", "es": "Aliasing de Nyquist", "ja": "ナイキスト折返し", "pt": "Aliasing de Nyquist", "it": "Aliasing di Nyquist", "ru": "Алиасинг Найквиста", "ko": "나이퀴스트 앨리어싱"},
	"quantization_noise": {"en": "Quantization Noise", "fr": "Bruit de quantification", "de": "Quantisierungsrauschen", "es": "Ruido de cuantización", "ja": "量子化ノイズ", "pt": "Ruído de quantização", "it": "Rumore di quantizzazione", "ru": "Шум квантования", "ko": "양자화 잡음"},
	"photoelectric_effect": {"en": "Photoelectric Effect", "fr": "Effet photoélectrique", "de": "Photoeffekt", "es": "Efecto fotoeléctrico", "ja": "光電効果", "pt": "Efeito fotoelétrico", "it": "Effetto fotoelettrico", "ru": "Фотоэффект", "ko": "광전 효과"},
	"de_broglie_wavelength": {"en": "De Broglie Wavelength", "fr": "Longueur d'onde de Broglie", "de": "De-Broglie-Wellenlänge", "es": "Longitud de onda de Broglie", "ja": "ド・ブロイ波長", "pt": "Comprimento de Broglie", "it": "Lunghezza d'onda di de Broglie", "ru": "Волна де Бройля", "ko": "드브로이 파장"},
	"uncertainty_principle": {"en": "Uncertainty Principle", "fr": "Principe d'incertitude", "de": "Unschärferelation", "es": "Principio de incertidumbre", "ja": "不確定性原理", "pt": "Princípio da incerteza", "it": "Principio di indeterminazione", "ru": "Принцип неопределённости", "ko": "불확정성 원리"},
	"particle_in_box": {"en": "Particle in a Box", "fr": "Particule dans une boîte", "de": "Teilchen im Kasten", "es": "Partícula en una caja", "ja": "井戸型ポテンシャル", "pt": "Partícula na caixa", "it": "Particella nella scatola", "ru": "Частица в ящике", "ko": "상자 속 입자"},
	"hydrogen_spectrum": {"en": "Hydrogen Spectrum", "fr": "Spectre de l'hydrogène", "de": "Wasserstoffspektrum", "es": "Espectro del hidrógeno", "ja": "水素原子スペクトル", "pt": "Espectro do hidrogênio", "it": "Spettro dell'idrogeno", "ru": "Спектр водорода", "ko": "수소 원자 스펙트럼"},
	"wien_displacement": {"en": "Wien Displacement", "fr": "Loi de Wien", "de": "Wiensches Verschiebungsgesetz", "es": "Ley de desplazamiento de Wien", "ja": "ウィーンの変位則", "pt": "Lei de deslocamento de Wien", "it": "Legge di spostamento di Wien", "ru": "Закон смещения Вина", "ko": "빈 변위 법칙"},
	"quantum_tunneling": {"en": "Quantum Tunneling", "fr": "Effet tunnel", "de": "Tunneleffekt", "es": "Efecto túnel", "ja": "トンネル効果", "pt": "Tunelamento quântico", "it": "Effetto tunnel", "ru": "Туннельный эффект", "ko": "양자 터널링"},
	"harmonic_oscillator": {"en": "Quantum Harmonic Oscillator", "fr": "Oscillateur harmonique quantique", "de": "Quantenharmonischer Oszillator", "es": "Oscilador armónico cuántico", "ja": "量子調和振動子", "pt": "Oscilador harmônico quântico", "it": "Oscillatore armonico quantistico", "ru": "Квантовый гармонический осциллятор", "ko": "양자 조화 진동자"},
	"wave_packet": {"en": "Wave Packet", "fr": "Paquet d'onde", "de": "Wellenpaket", "es": "Paquete de onda", "ja": "波束", "pt": "Pacote de onda", "it": "Pacchetto d'onda", "ru": "Волновой пакет", "ko": "파동 묶음"},
	"harmonic_wavefunction": {"en": "Harmonic Wavefunction", "fr": "Fonction d'onde harmonique", "de": "Harmonische Wellenfunktion", "es": "Función de onda armónica", "ja": "調和振動子波動関数", "pt": "Função de onda harmônica", "it": "Funzione d'onda armonica", "ru": "Волновая функция осциллятора", "ko": "조화 진동자 파동함수"},
	"hydrogen_wavefunction": {"en": "Hydrogen Wavefunction", "fr": "Fonction d'onde de l'hydrogène", "de": "Wasserstoff-Wellenfunktion", "es": "Función de onda del hidrógeno", "ja": "水素原子波動関数", "pt": "Função de onda do hidrogênio", "it": "Funzione d'onda dell'idrogeno", "ru": "Волновая функция водорода", "ko": "수소 원자 파동함수"},
	"rabi_oscillation": {"en": "Rabi Oscillation", "fr": "Oscillation de Rabi", "de": "Rabi-Oszillation", "es": "Oscilación de Rabi", "ja": "ラビ振動", "pt": "Oscilação de Rabi", "it": "Oscillazione di Rabi", "ru": "Осцилляции Раби", "ko": "라비 진동"},
	"bell_correlation": {"en": "Bell Correlation", "fr": "Corrélation de Bell", "de": "Bell-Korrelation", "es": "Correlación de Bell", "ja": "ベル相関", "pt": "Correlação de Bell", "it": "Correlazione di Bell", "ru": "Корреляции Белла", "ko": "벨 상관관계"},
	"fermi_dirac": {"en": "Fermi-Dirac", "fr": "Fermi-Dirac", "de": "Fermi-Dirac", "es": "Fermi-Dirac", "ja": "フェルミ・ディラック分布", "pt": "Fermi-Dirac", "it": "Fermi-Dirac", "ru": "Ферми-Дирака", "ko": "페르미-디랙 분포"},
	"bose_einstein": {"en": "Bose-Einstein", "fr": "Bose-Einstein", "de": "Bose-Einstein", "es": "Bose-Einstein", "ja": "ボース・アインシュタイン分布", "pt": "Bose-Einstein", "it": "Bose-Einstein", "ru": "Бозе-Эйнштейна", "ko": "보스-아인슈타인 분포"},
	"compton_scattering": {"en": "Compton Scattering", "fr": "Diffusion Compton", "de": "Compton-Streuung", "es": "Dispersión Compton", "ja": "コンプトン散乱", "pt": "Espalhamento Compton", "it": "Scattering Compton", "ru": "Комптоновское рассеяние", "ko": "콤프턴 산란"},
	"zeeman_effect": {"en": "Zeeman Effect", "fr": "Effet Zeeman", "de": "Zeeman-Effekt", "es": "Efecto Zeeman", "ja": "ゼーマン効果", "pt": "Efeito Zeeman", "it": "Effetto Zeeman", "ru": "Эффект Зеемана", "ko": "제만 효과"},
	"photon_number_density": {"en": "Photon Number Density", "fr": "Densité de photons", "de": "Photonenzahldichte", "es": "Densidad de fotones", "ja": "光子数密度", "pt": "Densidade de fótons", "it": "Densità di fotoni", "ru": "Плотность числа фотонов", "ko": "광자 수 밀도"},
	"gravity_model": {"en": "Gravity Model", "fr": "Modèle gravitaire", "de": "Gravitationsmodell", "es": "Modelo gravitatorio", "ja": "重力モデル", "pt": "Modelo gravitacional", "it": "Modello gravitazionale", "ru": "Гравитационная модель", "ko": "중력 모형"},
	"push_pull_factors": {"en": "Push-Pull Factors", "fr": "Facteurs push-pull", "de": "Push-Pull-Faktoren", "es": "Factores push-pull", "ja": "プッシュプル要因", "pt": "Fatores push-pull", "it": "Fattori push-pull", "ru": "Факторы притяжения-выталкивания", "ko": "푸시-풀 요인"},
	"urbanization_curve": {"en": "Urbanization Curve", "fr": "Courbe d'urbanisation", "de": "Urbanisierungskurve", "es": "Curva de urbanización", "ja": "都市化S字曲線", "pt": "Curva de urbanização", "it": "Curva di urbanizzazione", "ru": "Кривая урбанизации", "ko": "도시화 S곡선"},
	"rural_urban_migration": {"en": "Rural-Urban Migration", "fr": "Migration rurale-urbaine", "de": "Land-Stadt-Migration", "es": "Migración rural-urbana", "ja": "農村都市間移住", "pt": "Migração rural-urbana", "it": "Migrazione rurale-urbana", "ru": "Миграция село-город", "ko": "농촌-도시 이동"},
	"migration_network": {"en": "Migration Network", "fr": "Réseau migratoire", "de": "Migrationsnetzwerk", "es": "Red migratoria", "ja": "多都市移住ネットワーク", "pt": "Rede migratória", "it": "Rete migratoria", "ru": "Миграционная сеть", "ko": "다도시 이주 네트워크"},
	"distance_decay": {"en": "Distance Decay", "fr": "Décroissance avec la distance", "de": "Distanzabnahme", "es": "Decaimiento por distancia", "ja": "距離減衰", "pt": "Decaimento com a distância", "it": "Decadimento con la distanza", "ru": "Убывание с расстоянием", "ko": "거리 감쇠"},
	"chain_migration": {"en": "Chain Migration", "fr": "Migration en chaîne", "de": "Kettenmigration", "es": "Migración en cadena", "ja": "連鎖移住", "pt": "Migração em cadeia", "it": "Migrazione a catena", "ru": "Цепная миграция", "ko": "연쇄 이주"},
	"brain_drain": {"en": "Brain Drain", "fr": "Fuite des cerveaux", "de": "Braindrain", "es": "Fuga de cerebros", "ja": "頭脳流出", "pt": "Fuga de cérebros", "it": "Fuga di cervelli", "ru": "Утечка мозгов", "ko": "두뇌 유출"},
	"refugee_movement": {"en": "Refugee Movement", "fr": "Mouvement de réfugiés", "de": "Flüchtlingsbewegung", "es": "Movimiento de refugiados", "ja": "難民移動", "pt": "Movimento de refugiados", "it": "Movimento di rifugiati", "ru": "Движение беженцев", "ko": "난민 이동"},
	"interprovincial_migration": {"en": "Interprovincial Migration", "fr": "Migration interprovinciale", "de": "Interprovinzielle Migration", "es": "Migración interprovincial", "ja": "省間移住", "pt": "Migração interprovincial", "it": "Migrazione interprovinciale", "ru": "Межпровинциальная миграция", "ko": "성 간 이동"},
	"age_migration_profile": {"en": "Age Migration Profile", "fr": "Profil migratoire par âge", "de": "Altersmigrationsprofil", "es": "Perfil migratorio por edad", "ja": "年齢別移住率", "pt": "Perfil migratório por idade", "it": "Profilo migratorio per età", "ru": "Возрастной профиль миграции", "ko": "연령별 이동률"},
	"step_migration": {"en": "Step Migration", "fr": "Migration par étapes", "de": "Stufenmigration", "es": "Migración por etapas", "ja": "段階移住", "pt": "Migração por etapas", "it": "Migrazione a tappe", "ru": "Ступенчатая миграция", "ko": "단계 이주"},
	"diaspora_growth": {"en": "Diaspora Growth", "fr": "Croissance de la diaspora", "de": "Diaspora-Wachstum", "es": "Crecimiento de la diáspora", "ja": "ディアスポラ成長", "pt": "Crescimento da diáspora", "it": "Crescita della diaspora", "ru": "Рост диаспоры", "ko": "디아스포라 성장"},
	"return_migration": {"en": "Return Migration", "fr": "Migration de retour", "de": "Rückwanderung", "es": "Migración de retorno", "ja": "帰還移住", "pt": "Migração de retorno", "it": "Migrazione di ritorno", "ru": "Возвратная миграция", "ko": "귀환 이주"},
	"climate_migration": {"en": "Climate Migration", "fr": "Migration climatique", "de": "Klimamigration", "es": "Migración climática", "ja": "気候移民", "pt": "Migração climática", "it": "Migrazione climatica", "ru": "Климатическая миграция", "ko": "기후 이주"},
	"assimilation_model": {"en": "Assimilation Model", "fr": "Modèle d'assimilation", "de": "Assimilationsmodell", "es": "Modelo de asimilación", "ja": "同化モデル", "pt": "Modelo de assimilação", "it": "Modello di assimilazione", "ru": "Модель ассимиляции", "ko": "동화 모형"},
	"prisoners_dilemma": {"en": "Prisoner Dilemma", "fr": "Dilemme du prisonnier", "de": "Gefangenendilemma", "es": "Dilema del prisionero", "ja": "囚人のジレンマ", "pt": "Dilema do prisioneiro", "it": "Dilemma del prigioniero", "ru": "Дилемма заключённого", "ko": "죄수의 딜레마"},
	"mixed_strategy": {"en": "Mixed Strategy", "fr": "Stratégie mixte", "de": "Gemischte Strategie", "es": "Estrategia mixta", "ja": "混合戦略", "pt": "Estratégia mista", "it": "Strategia mista", "ru": "Смешанная стратегия", "ko": "혼합 전략"},
	"chicken_game": {"en": "Chicken Game", "fr": "Jeu de la poule mouillée", "de": "Feiglingsspiel", "es": "Juego del gallina", "ja": "チキンゲーム", "pt": "Jogo do frango", "it": "Gioco del pollo", "ru": "Игра в труса", "ko": "치킨 게임"},
	"stag_hunt": {"en": "Stag Hunt", "fr": "Chasse au cerf", "de": "Hirschjagd", "es": "Caza del ciervo", "ja": "シカ狩りゲーム", "pt": "Caça ao veado", "it": "Caccia al cervo", "ru": "Охота на оленя", "ko": "사슴 사냥"},
	"battle_of_sexes": {"en": "Battle of the Sexes", "fr": "Bataille des sexes", "de": "Kampf der Geschlechter", "es": "Batalla de los sexos", "ja": "男女の争い", "pt": "Batalha dos sexos", "it": "Battaglia dei sessi", "ru": "Семейный спор", "ko": "성대결 게임"},
	"ultimatum_game": {"en": "Ultimatum Game", "fr": "Jeu de l'ultimatum", "de": "Ultimatumspiel", "es": "Juego del ultimátum", "ja": "最後通牒ゲーム", "pt": "Jogo do ultimato", "it": "Gioco dell'ultimatum", "ru": "Ультиматум", "ko": "최후통첩 게임"},
	"dictator_game": {"en": "Dictator Game", "fr": "Jeu du dictateur", "de": "Diktatorspiel", "es": "Juego del dictador", "ja": "独裁者ゲーム", "pt": "Jogo do ditador", "it": "Gioco del dittatore", "ru": "Игра диктатора", "ko": "독재자 게임"},
	"public_goods_game": {"en": "Public Goods Game", "fr": "Jeu des biens publics", "de": "Öffentliche-Güter-Spiel", "es": "Juego de bienes públicos", "ja": "公共財ゲーム", "pt": "Jogo dos bens públicos", "it": "Gioco dei beni pubblici", "ru": "Игра общественных благ", "ko": "공공재 게임"},
	"iterated_pd": {"en": "Iterated PD", "fr": "Dilemme itéré", "de": "Iteriertes Gefangenendilemma", "es": "Dilema iterado", "ja": "繰り返し囚人のジレンマ", "pt": "Dilema iterado", "it": "Dilemma iterato", "ru": "Повторяющаяся дилемма", "ko": "반복 죄수의 딜레마"},
	"replicator_dynamics": {"en": "Replicator Dynamics", "fr": "Dynamique du réplicateur", "de": "Replikatordynamik", "es": "Dinámica del replicador", "ja": "レプリケータ動学", "pt": "Dinâmica do replicador", "it": "Dinamica del replicatore", "ru": "Репликаторная динамика", "ko": "복제자 동역학"},
	"hawk_dove": {"en": "Hawk-Dove", "fr": "Faucon-colombe", "de": "Falke-Taube", "es": "Halcón-paloma", "ja": "タカハトゲーム", "pt": "Falcão-pomba", "it": "Falco-colomba", "ru": "Ястребы и голуби", "ko": "매-비둘기 게임"},
	"coordination_network": {"en": "Coordination Network", "fr": "Réseau de coordination", "de": "Koordinationsnetzwerk", "es": "Red de coordinación", "ja": "ネットワーク協調ゲーム", "pt": "Rede de coordenação", "it": "Rete di coordinamento", "ru": "Сетевая координация", "ko": "네트워크 조정 게임"},
	"auction_first_price": {"en": "First-Price Auction", "fr": "Enchère au premier prix", "de": "Erstpreisauktion", "es": "Subasta de primer precio", "ja": "ファーストプライスオークション", "pt": "Leilão de primeiro preço", "it": "Asta al primo prezzo", "ru": "Аукцион первой цены", "ko": "최고가 밀봉 경매"},
	"auction_second_price": {"en": "Second-Price Auction", "fr": "Enchère au second prix", "de": "Zweitpreisauktion", "es": "Subasta de segundo precio", "ja": "セカンドプライスオークション", "pt": "Leilão de segundo preço", "it": "Asta al secondo prezzo", "ru": "Аукцион второй цены", "ko": "차가 밀봉 경매"},
	"signaling_game": {"en": "Signaling Game", "fr": "Jeu de signal", "de": "Signalspiel", "es": "Juego de señales", "ja": "シグナリングゲーム", "pt": "Jogo de sinalização", "it": "Gioco di segnalazione", "ru": "Сигнальная игра", "ko": "신호 게임"},
	"supply_demand": {"en": "Supply & Demand", "fr": "Offre et demande", "de": "Angebot und Nachfrage", "es": "Oferta y demanda", "ja": "需給均衡", "pt": "Oferta e demanda", "it": "Domanda e offerta", "ru": "Спрос и предложение", "ko": "수요공급 균형"},
	"price_elasticity": {"en": "Price Elasticity", "fr": "Élasticité-prix", "de": "Preiselastizität", "es": "Elasticidad precio", "ja": "価格弾力性", "pt": "Elasticidade-preço", "it": "Elasticità del prezzo", "ru": "Ценовая эластичность", "ko": "가격 탄력성"},
	"cobweb_model": {"en": "Cobweb Model", "fr": "Modèle de la toile d'araignée", "de": "Spinnwebmodell", "es": "Modelo de telaraña", "ja": "くもの巣モデル", "pt": "Modelo da teia de aranha", "it": "Modello della ragnatela", "ru": "Паутинообразная модель", "ko": "거미줄 모형"},
	"solow_growth": {"en": "Solow Growth", "fr": "Croissance de Solow", "de": "Solow-Wachstum", "es": "Crecimiento de Solow", "ja": "ソローモデル", "pt": "Crescimento de Solow", "it": "Crescita di Solow", "ru": "Модель Солоу", "ko": "솔로우 성장 모형"},
	"keynesian_multiplier": {"en": "Keynesian Multiplier", "fr": "Multiplicateur keynésien", "de": "Keynes-Multiplikator", "es": "Multiplicador keynesiano", "ja": "ケインズ乗数", "pt": "Multiplicador keynesiano", "it": "Moltiplicatore keynesiano", "ru": "Кейнсианский мультипликатор", "ko": "케인즈 승수"},
	"is_curve": {"en": "IS Curve", "fr": "Courbe IS", "de": "IS-Kurve", "es": "Curva IS", "ja": "IS曲線", "pt": "Curva IS", "it": "Curva IS", "ru": "Кривая IS", "ko": "IS 곡선"},
	"phillips_curve": {"en": "Phillips Curve", "fr": "Courbe de Phillips", "de": "Phillips-Kurve", "es": "Curva de Phillips", "ja": "フィリップス曲線", "pt": "Curva de Phillips", "it": "Curva di Phillips", "ru": "Кривая Филлипса", "ko": "필립스 곡선"},
	"okun_law": {"en": "Okun Law", "fr": "Loi d'Okun", "de": "Okunsches Gesetz", "es": "Ley de Okun", "ja": "オークンの法則", "pt": "Lei de Okun", "it": "Legge di Okun", "ru": "Закон Оукена", "ko": "오쿤 법칙"},
	"utility_maximization": {"en": "Utility Maximization", "fr": "Maximisation de l'utilité", "de": "Nutzenmaximierung", "es": "Maximización de utilidad", "ja": "効用最大化", "pt": "Maximização da utilidade", "it": "Massimizzazione dell'utilità", "ru": "Максимизация полезности", "ko": "효용 극대화"},
	"indifference_curve": {"en": "Indifference Curve", "fr": "Courbe d'indifférence", "de": "Indifferenzkurve", "es": "Curva de indiferencia", "ja": "無差別曲線", "pt": "Curva de indiferença", "it": "Curva di indifferenza", "ru": "Кривая безразличия", "ko": "무차별 곡선"},
	"lorenz_curve": {"en": "Lorenz Curve", "fr": "Courbe de Lorenz", "de": "Lorenz-Kurve", "es": "Curva de Lorenz", "ja": "ローレンツ曲線", "pt": "Curva de Lorenz", "it": "Curva di Lorenz", "ru": "Кривая Лоренца", "ko": "로렌츠 곡선"},
	"compound_interest": {"en": "Compound Interest", "fr": "Intérêts composés", "de": "Zinseszins", "es": "Interés compuesto", "ja": "複利計算", "pt": "Juros compostos", "it": "Interesse composto", "ru": "Сложные проценты", "ko": "복리 계산"},
	"net_present_value": {"en": "Net Present Value", "fr": "Valeur actuelle nette", "de": "Kapitalwert", "es": "Valor actual neto", "ja": "正味現在価値", "pt": "Valor presente líquido", "it": "Valore attuale netto", "ru": "Чистая приведённая стоимость", "ko": "순현재가치"},
	"cost_curves": {"en": "Cost Curves", "fr": "Courbes de coût", "de": "Kostenkurven", "es": "Curvas de coste", "ja": "費用曲線", "pt": "Curvas de custo", "it": "Curve di costo", "ru": "Кривые издержек", "ko": "비용 곡선"},
	"monopoly_markup": {"en": "Monopoly Markup", "fr": "Marge de monopole", "de": "Monopolaufschlag", "es": "Margen de monopolio", "ja": "独占マークアップ", "pt": "Margem de monopólio", "it": "Markup di monopolio", "ru": "Монопольная наценка", "ko": "독점 가산"},
	"pigou_tax": {"en": "Pigouvian Tax", "fr": "Taxe pigouvienne", "de": "Pigou-Steuer", "es": "Impuesto pigouviano", "ja": "ピグー税", "pt": "Imposto pigouviano", "it": "Tassa pigouviana", "ru": "Налог Пигу", "ko": "피구세"},
	"ppp_exchange": {"en": "Purchasing Power Parity", "fr": "Parité de pouvoir d'achat", "de": "Kaufkraftparität", "es": "Paridad de poder adquisitivo", "ja": "購買力平価", "pt": "Paridade do poder de compra", "it": "Parità di potere d'acquisto", "ru": "Паритет покупательной способности", "ko": "구매력 평가"},
	"opinion_dynamics": {"en": "Opinion Dynamics", "fr": "Dynamique d'opinion", "de": "Meinungsdynamik", "es": "Dinámica de opinión", "ja": "意見動学", "pt": "Dinâmica de opinião", "it": "Dinamica di opinione", "ru": "Динамика мнений", "ko": "의견 동역학"},
	"threshold_contagion": {"en": "Threshold Contagion", "fr": "Contagion à seuil", "de": "Schwellen-Ansteckung", "es": "Contagio por umbral", "ja": "閾値伝染", "pt": "Contágio por limiar", "it": "Contagio a soglia", "ru": "Пороговое заражение", "ko": "임계 전염"},
	"diffusion_of_innovation": {"en": "Innovation Diffusion", "fr": "Diffusion d'innovation", "de": "Innovationsdiffusion", "es": "Difusión de innovación", "ja": "イノベーション拡散", "pt": "Difusão de inovação", "it": "Diffusione dell'innovazione", "ru": "Диффузия инноваций", "ko": "혁신 확산"},
	"social_influence": {"en": "Social Influence", "fr": "Influence sociale", "de": "Sozialer Einfluss", "es": "Influencia social", "ja": "社会的影響", "pt": "Influência social", "it": "Influenza sociale", "ru": "Социальное влияние", "ko": "사회적 동조"},
	"segregation_model": {"en": "Schelling Segregation", "fr": "Ségrégation de Schelling", "de": "Schelling-Segregation", "es": "Segregación de Schelling", "ja": "シェリング分離モデル", "pt": "Segregação de Schelling", "it": "Segregazione di Schelling", "ru": "Модель сегрегации Шеллинга", "ko": "셸링 분리 모형"},
	"network_closure": {"en": "Network Closure", "fr": "Fermeture de réseau", "de": "Netzwerkschließung", "es": "Cierre de red", "ja": "ネットワーク閉包", "pt": "Fechamento de rede", "it": "Chiusura di rete", "ru": "Замыкание сети", "ko": "네트워크 폐쇄"},
	"status_hierarchy": {"en": "Status Hierarchy", "fr": "Hiérarchie de statut", "de": "Statushierarchie", "es": "Jerarquía de estatus", "ja": "地位階層", "pt": "Hierarquia de status", "it": "Gerarchia di status", "ru": "Иерархия статусов", "ko": "지위 위계"},
	"collective_action": {"en": "Collective Action", "fr": "Action collective", "de": "Kollektives Handeln", "es": "Acción colectiva", "ja": "集合行為", "pt": "Ação coletiva", "it": "Azione collettiva", "ru": "Коллективное действие", "ko": "집단 행동"},
	"rumor_spreading": {"en": "Rumor Spreading", "fr": "Propagation de rumeurs", "de": "Gerüchteverbreitung", "es": "Propagación de rumores", "ja": "噂の拡散", "pt": "Propagação de boatos", "it": "Diffusione di voci", "ru": "Распространение слухов", "ko": "루머 확산"},
	"cultural_drift": {"en": "Cultural Drift", "fr": "Dérive culturelle", "de": "Kulturelle Drift", "es": "Deriva cultural", "ja": "文化漂動", "pt": "Deriva cultural", "it": "Deriva culturale", "ru": "Культурный дрейф", "ko": "문화 표류"},
	"trust_game": {"en": "Trust Game", "fr": "Jeu de confiance", "de": "Vertrauensspiel", "es": "Juego de confianza", "ja": "信頼ゲーム", "pt": "Jogo da confiança", "it": "Gioco della fiducia", "ru": "Игра доверия", "ko": "신뢰 게임"},
	"social_mobility": {"en": "Social Mobility", "fr": "Mobilité sociale", "de": "Soziale Mobilität", "es": "Movilidad social", "ja": "社会移動", "pt": "Mobilidade social", "it": "Mobilità sociale", "ru": "Социальная мобильность", "ko": "세대 간 이동"},
	"crime_deterrence": {"en": "Crime Deterrence", "fr": "Dissuasion du crime", "de": "Kriminalitätsabschreckung", "es": "Disuasión del crimen", "ja": "犯罪抑止", "pt": "Dissuasão do crime", "it": "Deterrenza del crimine", "ru": "Сдерживание преступности", "ko": "범죄 억제"},
	"digital_divide": {"en": "Digital Divide", "fr": "Fracture numérique", "de": "Digitale Kluft", "es": "Brecha digital", "ja": "デジタルデバイド", "pt": "Exclusão digital", "it": "Divario digitale", "ru": "Цифровой разрыв", "ko": "디지털 격차"},
	"household_size": {"en": "Household Size", "fr": "Taille des ménages", "de": "Haushaltsgröße", "es": "Tamaño del hogar", "ja": "世帯規模", "pt": "Tamanho do domicílio", "it": "Dimensione familiare", "ru": "Размер домохозяйства", "ko": "가구 규모"},
	"social_capital": {"en": "Social Capital", "fr": "Capital social", "de": "Sozialkapital", "es": "Capital social", "ja": "社会関係資本", "pt": "Capital social", "it": "Capitale sociale", "ru": "Социальный капитал", "ko": "사회적 자본"},
	"greenshields_model": {"en": "Greenshields Model", "fr": "Modèle de Greenshields", "de": "Greenshields-Modell", "es": "Modelo de Greenshields", "ja": "グリーンシールズモデル", "pt": "Modelo de Greenshields", "it": "Modello di Greenshields", "ru": "Модель Гриншилдса", "ko": "그린실즈 모형"},
	"car_following": {"en": "Car Following", "fr": "Modèle de poursuite", "de": "Fahrzeugfolgemodell", "es": "Modelo de seguimiento", "ja": "追従モデル", "pt": "Modelo de seguimento", "it": "Modello di inseguimento", "ru": "Модель следования", "ko": "차량 추종 모형"},
	"traffic_fundamental": {"en": "Fundamental Diagram", "fr": "Diagramme fondamental", "de": "Fundamentaldiagramm", "es": "Diagrama fundamental", "ja": "交通流基本図", "pt": "Diagrama fundamental", "it": "Diagramma fondamentale", "ru": "Основная диаграмма потока", "ko": "교통류 기본도"},
	"bottleneck_queue": {"en": "Bottleneck Queue", "fr": "File au goulot", "de": "Engpasswarteschlange", "es": "Cola de cuello de botella", "ja": "ボトルネック待ち行列", "pt": "Fila de gargalo", "it": "Coda al collo di bottiglia", "ru": "Очередь у узкого места", "ko": "병목 대기행렬"},
	"trip_generation": {"en": "Trip Generation", "fr": "Génération de déplacements", "de": "Verkehrserzeugung", "es": "Generación de viajes", "ja": "トリップ発生", "pt": "Geração de viagens", "it": "Generazione di viaggi", "ru": "Генерация поездок", "ko": "통행 발생"},
	"modal_split": {"en": "Modal Split", "fr": "Répartition modale", "de": "Modal Split", "es": "Reparto modal", "ja": "交通手段分担", "pt": "Divisão modal", "it": "Ripartizione modale", "ru": "Модальное расщепление", "ko": "수단 분담"},
	"braess_paradox": {"en": "Braess Paradox", "fr": "Paradoxe de Braess", "de": "Braess-Paradoxon", "es": "Paradoja de Braess", "ja": "ブライスのパラドックス", "pt": "Paradoxo de Braess", "it": "Paradosso di Braess", "ru": "Парадокс Браеса", "ko": "브레스 역설"},
	"user_equilibrium": {"en": "User Equilibrium", "fr": "Équilibre utilisateur", "de": "Nutzergleichgewicht", "es": "Equilibrio del usuario", "ja": "利用者均衡", "pt": "Equilíbrio do usuário", "it": "Equilibrio dell'utente", "ru": "Пользовательское равновесие", "ko": "사용자 균형"},
	"transit_frequency": {"en": "Transit Frequency", "fr": "Fréquence de passage", "de": "Taktfrequenz", "es": "Frecuencia de tránsito", "ja": "バス発車間隔", "pt": "Frequência de trânsito", "it": "Frequenza del transito", "ru": "Частота рейсов", "ko": "버스 배차 간격"},
	"congestion_pricing": {"en": "Congestion Pricing", "fr": "Tarification de la congestion", "de": "Staupreis", "es": "Tarificación de congestión", "ja": "混雑課金", "pt": "Tarifação de congestionamento", "it": "Tariffazione della congestione", "ru": "Плата за заторы", "ko": "혼잡 통행료"},
	"parking_demand": {"en": "Parking Demand", "fr": "Demande de stationnement", "de": "Parkraumnachfrage", "es": "Demanda de estacionamiento", "ja": "駐車需要", "pt": "Demanda de estacionamento", "it": "Domanda di parcheggio", "ru": "Спрос на парковку", "ko": "주차 수요"},
	"pedestrian_flow": {"en": "Pedestrian Flow", "fr": "Flux piéton", "de": "Fußgängerstrom", "es": "Flujo peatonal", "ja": "歩行者流", "pt": "Fluxo de pedestres", "it": "Flusso pedonale", "ru": "Пешеходный поток", "ko": "보행자 흐름"},
	"signal_timing": {"en": "Signal Timing", "fr": "Réglage des feux", "de": "Signalzeitenplan", "es": "Temporización de semáforos", "ja": "信号現示", "pt": "Temporização de semáforos", "it": "Tempistica semaforica", "ru": "Расчёт сигналов", "ko": "신호 시간"},
	"accident_risk": {"en": "Accident Risk", "fr": "Risque d'accident", "de": "Unfallrisiko", "es": "Riesgo de accidente", "ja": "事故リスク", "pt": "Risco de acidente", "it": "Rischio di incidente", "ru": "Риск ДТП", "ko": "사고 위험"},
	"last_mile_logistics": {"en": "Last-Mile Logistics", "fr": "Logistique du dernier km", "de": "Letzte-Meile-Logistik", "es": "Logística de última milla", "ja": "ラストワンマイル物流", "pt": "Logística de última milha", "it": "Logistica dell'ultimo miglio", "ru": "Логистика последней мили", "ko": "라스트마일 물류"},
	"black_scholes": {"en": "Black-Scholes", "fr": "Black-Scholes", "de": "Black-Scholes", "es": "Black-Scholes", "ja": "ブラック・ショールズ", "pt": "Black-Scholes", "it": "Black-Scholes", "ru": "Блэка-Шоулза", "ko": "블랙-숄즈"},
	"option_payoff": {"en": "Option Payoff", "fr": "Gain d'option", "de": "Optionsauszahlung", "es": "Pago de opción", "ja": "オプション損益", "pt": "Payoff da opção", "it": "Payoff dell'opzione", "ru": "Выплата опциона", "ko": "옵션 손익"},
	"binomial_tree": {"en": "Binomial Tree", "fr": "Arbre binomial", "de": "Binomialbaum", "es": "Árbol binomial", "ja": "二項ツリー", "pt": "Árvore binomial", "it": "Albero binomiale", "ru": "Биномиальное дерево", "ko": "이항 트리"},
	"portfolio_frontier": {"en": "Portfolio Frontier", "fr": "Frontière efficiente", "de": "Effizienzgrenze", "es": "Frontera de cartera", "ja": "ポートフォリオフロンティア", "pt": "Fronteira de portfólio", "it": "Frontiera di portafoglio", "ru": "Граница портфеля", "ko": "포트폴리오 프론티어"},
	"capm": {"en": "CAPM", "fr": "MEDAF", "de": "CAPM", "es": "CAPM", "ja": "CAPM", "pt": "CAPM", "it": "CAPM", "ru": "CAPM", "ko": "CAPM"},
	"bond_pricing": {"en": "Bond Pricing", "fr": "Valorisation d'obligation", "de": "Anleihenbewertung", "es": "Valoración de bonos", "ja": "債券価格", "pt": "Precificação de títulos", "it": "Prezzo delle obbligazioni", "ru": "Оценка облигаций", "ko": "채권 가격"},
	"duration_convexity": {"en": "Duration & Convexity", "fr": "Duration et convexité", "de": "Duration und Konvexität", "es": "Duración y convexidad", "ja": "デュレーションと凸性", "pt": "Duração e convexidade", "it": "Duration e convessità", "ru": "Дюрация и выпуклость", "ko": "듀레이션과 볼록성"},
	"annuity_pv": {"en": "Annuity PV", "fr": "VA d'annuité", "de": "Rentenbarwert", "es": "VA de anualidad", "ja": "年金現在価値", "pt": "VP de anuidade", "it": "VA di rendita", "ru": "Аннуитет PV", "ko": "연금 현재가치"},
	"value_at_risk": {"en": "Value at Risk", "fr": "Valeur en risque", "de": "Value at Risk", "es": "Valor en riesgo", "ja": "バリューアットリスク", "pt": "Valor em risco", "it": "Valore a rischio", "ru": "Стоимость под риском", "ko": "VaR"},
	"sharpe_ratio": {"en": "Sharpe Ratio", "fr": "Ratio de Sharpe", "de": "Sharpe-Ratio", "es": "Ratio de Sharpe", "ja": "シャープレシオ", "pt": "Índice de Sharpe", "it": "Indice di Sharpe", "ru": "Коэффициент Шарпа", "ko": "샤프 비율"},
	"geometric_brownian": {"en": "Geometric Brownian", "fr": "Brownien géométrique", "de": "Geometrische Brownsche Bewegung", "es": "Browniano geométrico", "ja": "幾何ブラウン運動", "pt": "Browniano geométrico", "it": "Moto browniano geometrico", "ru": "Геометрическое броуновское движение", "ko": "기하 브라운 운동"},
	"monte_carlo_option": {"en": "Monte Carlo Option", "fr": "Option de Monte-Carlo", "de": "Monte-Carlo-Option", "es": "Opción de Monte Carlo", "ja": "モンテカルロオプション", "pt": "Opção de Monte Carlo", "it": "Opzione Monte Carlo", "ru": "Опцион Монте-Карло", "ko": "몬테카를로 옵션"},
	"interest_rate_swap": {"en": "Interest Rate Swap", "fr": "Swap de taux", "de": "Zinsswap", "es": "Swap de tipos", "ja": "金利スワップ", "pt": "Swap de taxa de juros", "it": "Interest rate swap", "ru": "Процентный своп", "ko": "금리 스왑"},
	"loan_amortization": {"en": "Loan Amortization", "fr": "Amortissement d'emprunt", "de": "Kredittilgung", "es": "Amortización de préstamo", "ja": "ローン償還", "pt": "Amortização de empréstimo", "it": "Ammortamento del prestito", "ru": "Амортизация кредита", "ko": "대출 상환"},
	"dividend_discount": {"en": "Dividend Discount", "fr": "Actualisation des dividendes", "de": "Dividendenabzinsung", "es": "Descuento de dividendos", "ja": "配当割引", "pt": "Desconto de dividendos", "it": "Sconto dei dividendi", "ru": "Дисконтирование дивидендов", "ko": "배당 할인"},
	"credit_spread": {"en": "Credit Spread", "fr": "Spread de crédit", "de": "Kreditspread", "es": "Diferencial de crédito", "ja": "クレジットスプレッド", "pt": "Spread de crédito", "it": "Spread creditizio", "ru": "Кредитный спред", "ko": "신용 스프레드"},
	"gutenberg_richter": {"en": "Gutenberg-Richter", "fr": "Gutenberg-Richter", "de": "Gutenberg-Richter", "es": "Gutenberg-Richter", "ja": "グーテンベルク・リヒター則", "pt": "Gutenberg-Richter", "it": "Gutenberg-Richter", "ru": "Гутенберга-Рихтера", "ko": "구텐베르크-리히터 법칙"},
	"richter_energy": {"en": "Earthquake Energy", "fr": "Énergie sismique", "de": "Erdbebenenergie", "es": "Energía sísmica", "ja": "地震エネルギー", "pt": "Energia sísmica", "it": "Energia sismica", "ru": "Энергия землетрясения", "ko": "지진 에너지"},
	"seismic_wave_speed": {"en": "Seismic Wave Speed", "fr": "Vitesse des ondes sismiques", "de": "Seismische Wellengeschwindigkeit", "es": "Velocidad de ondas sísmicas", "ja": "地震波速度", "pt": "Velocidade de ondas sísmicas", "it": "Velocità delle onde sismiche", "ru": "Скорость сейсмических волн", "ko": "지진파 속도"},
	"ocean_floor_subsidence": {"en": "Ocean Floor Subsidence", "fr": "Subsidence du plancher océanique", "de": "Meeresbodensenkung", "es": "Subsidencia del fondo oceánico", "ja": "海底沈降", "pt": "Subsidência do fundo oceânico", "it": "Subsidenza del fondale", "ru": "Оседание океанского дна", "ko": "해저 침강"},
	"geothermal_gradient": {"en": "Geothermal Gradient", "fr": "Gradient géothermique", "de": "Geothermischer Gradient", "es": "Gradiente geotérmico", "ja": "地温勾配", "pt": "Gradiente geotérmico", "it": "Gradiente geotermico", "ru": "Геотермический градиент", "ko": "지온 구배"},
	"groundwater_drawdown": {"en": "Groundwater Drawdown", "fr": "Rabattement de nappe", "de": "Grundwasserabsenkung", "es": "Descenso del nivel freático", "ja": "地下水位低下", "pt": "Rebaixamento do lençol", "it": "Abbassamento della falda", "ru": "Понижение уровня подземных вод", "ko": "지하수위 강하"},
	"soil_erosion": {"en": "Soil Erosion", "fr": "Érosion du sol", "de": "Bodenerosion", "es": "Erosión del suelo", "ja": "土壌侵食", "pt": "Erosão do solo", "it": "Erosione del suolo", "ru": "Эрозия почвы", "ko": "토양 침식"},
	"chemical_weathering": {"en": "Chemical Weathering", "fr": "Altération chimique", "de": "Chemische Verwitterung", "es": "Meteorización química", "ja": "化学的風化", "pt": "Intemperismo químico", "it": "Alterazione chimica", "ru": "Химическое выветривание", "ko": "화학적 풍화"},
	"atmospheric_lapse": {"en": "Lapse Rate", "fr": "Gradient thermique", "de": "Temperaturgradient", "es": "Gradiente térmico", "ja": "気温減率", "pt": "Gradiente térmico", "it": "Gradiente termico", "ru": "Температурный градиент", "ko": "기온 감률"},
	"peak_discharge": {"en": "Peak Discharge", "fr": "Débit de pointe", "de": "Spitzenabfluss", "es": "Caudal máximo", "ja": "ピーク流量", "pt": "Vazão de pico", "it": "Portata di picco", "ru": "Пиковый расход", "ko": "첨두 유량"},
	"glacier_mass_balance": {"en": "Glacier Mass Balance", "fr": "Bilan de masse glaciaire", "de": "Gletschermassenbilanz", "es": "Balance de masa glaciar", "ja": "氷河質量収支", "pt": "Balanço de massa glacial", "it": "Bilancio di massa glaciale", "ru": "Баланс массы ледника", "ko": "빙하 질량 수지"},
	"isostatic_rebound": {"en": "Isostatic Rebound", "fr": "Rebond isostatique", "de": "Isostatischer Rückprall", "es": "Rebote isostático", "ja": "アイソスタシー回復", "pt": "Rebote isostático", "it": "Rimbalzo isostatico", "ru": "Изостатический подъём", "ko": "빙하 후 융기"},
	"sediment_transport": {"en": "Sediment Transport", "fr": "Transport sédimentaire", "de": "Sedimenttransport", "es": "Transporte de sedimentos", "ja": "流砂輸送", "pt": "Transporte de sedimentos", "it": "Trasporto di sedimenti", "ru": "Перенос наносов", "ko": "유사 이송"},
	"aquifer_recharge": {"en": "Aquifer Recharge", "fr": "Recharge d'aquifère", "de": "Grundwasserneubildung", "es": "Recarga de acuífero", "ja": "帯水層涵養", "pt": "Recarga de aquífero", "it": "Ricarica della falda", "ru": "Подпитка водоносного слоя", "ko": "대수층 함양"},
	"magma_cooling": {"en": "Magma Cooling", "fr": "Refroidissement du magma", "de": "Magmaabkühlung", "es": "Enfriamiento del magma", "ja": "マグマ冷却", "pt": "Resfriamento do magma", "it": "Raffreddamento del magma", "ru": "Остывание магмы", "ko": "마그마 냉각"},
	"isotope_fractionation": {"en": "Isotope Fractionation", "fr": "Fractionnement isotopique", "de": "Isotopenfraktionierung", "es": "Fraccionamiento isotópico", "ja": "酸素同位体分別", "pt": "Fracionamento isotópico", "it": "Frazionamento isotopico", "ru": "Изотопное фракционирование", "ko": "산소 동위원소 분별"},
	"orbital_velocity": {"en": "Orbital Velocity", "fr": "Vitesse orbitale", "de": "Bahngeschwindigkeit", "es": "Velocidad orbital", "ja": "軌道速度", "pt": "Velocidade orbital", "it": "Velocità orbitale", "ru": "Орбитальная скорость", "ko": "궤도 속도"},
	"hill_sphere": {"en": "Hill Sphere", "fr": "Sphère de Hill", "de": "Hill-Sphäre", "es": "Esfera de Hill", "ja": "ヒル球", "pt": "Esfera de Hill", "it": "Sfera di Hill", "ru": "Сфера Хилла", "ko": "힐 구"},
	"stellar_magnitude": {"en": "Stellar Magnitude", "fr": "Magnitude stellaire", "de": "Scheinbare Helligkeit", "es": "Magnitud estelar", "ja": "視等級", "pt": "Magnitude estelar", "it": "Magnitudine stellare", "ru": "Звёздная величина", "ko": "겉보기 등급"},
	"parallax_distance": {"en": "Parallax Distance", "fr": "Distance par parallaxe", "de": "Parallaxenentfernung", "es": "Distancia por paralaje", "ja": "年周視差", "pt": "Distância por paralaxe", "it": "Distanza di parallasse", "ru": "Параллакс", "ko": "시차 거리"},
	"hr_main_sequence": {"en": "Main Sequence", "fr": "Séquence principale", "de": "Hauptreihe", "es": "Secuencia principal", "ja": "主系列星", "pt": "Sequência principal", "it": "Sequenza principale", "ru": "Главная последовательность", "ko": "주계열성 관계"},
	"stellar_lifetime": {"en": "Stellar Lifetime", "fr": "Durée de vie stellaire", "de": "Sternlebensdauer", "es": "Vida estelar", "ja": "恒星寿命", "pt": "Vida estelar", "it": "Vita stellare", "ru": "Время жизни звезды", "ko": "항성 수명"},
	"schwarzschild_radius": {"en": "Schwarzschild Radius", "fr": "Rayon de Schwarzschild", "de": "Schwarzschild-Radius", "es": "Radio de Schwarzschild", "ja": "シュバルツシルト半径", "pt": "Raio de Schwarzschild", "it": "Raggio di Schwarzschild", "ru": "Радиус Шварцшильда", "ko": "슈바르츠실트 반지름"},
	"hubble_law": {"en": "Hubble Law", "fr": "Loi de Hubble", "de": "Hubble-Gesetz", "es": "Ley de Hubble", "ja": "ハッブルの法則", "pt": "Lei de Hubble", "it": "Legge di Hubble", "ru": "Закон Хаббла", "ko": "허블 법칙"},
	"cosmological_redshift": {"en": "Cosmological Redshift", "fr": "Décalage cosmologique", "de": "Kosmologische Rotverschiebung", "es": "Corrimiento cosmológico", "ja": "宇宙論的赤方偏移", "pt": "Desvio cosmológico", "it": "Redshift cosmologico", "ru": "Космологическое красное смещение", "ko": "우주론적 적색편이"},
	"scale_factor": {"en": "Scale Factor", "fr": "Facteur d'échelle", "de": "Skalenfaktor", "es": "Factor de escala", "ja": "スケール因子", "pt": "Fator de escala", "it": "Fattore di scala", "ru": "Масштабный фактор", "ko": "우주 척도인자"},
	"roche_limit": {"en": "Roche Limit", "fr": "Limite de Roche", "de": "Roche-Grenze", "es": "Límite de Roche", "ja": "ロシュ限界", "pt": "Limite de Roche", "it": "Limite di Roche", "ru": "Предел Роша", "ko": "로슈 한계"},
	"tidal_force": {"en": "Tidal Force", "fr": "Force de marée", "de": "Gezeitenkraft", "es": "Fuerza de marea", "ja": "潮汐力", "pt": "Força de maré", "it": "Forza di marea", "ru": "Приливная сила", "ko": "조석력"},
	"synodic_period": {"en": "Synodic Period", "fr": "Période synodique", "de": "Synodische Periode", "es": "Período sinódico", "ja": "会合周期", "pt": "Período sinódico", "it": "Periodo sinodico", "ru": "Синодический период", "ko": "회합 주기"},
	"habitable_zone": {"en": "Habitable Zone", "fr": "Zone habitable", "de": "Habitable Zone", "es": "Zona habitable", "ja": "ハビタブルゾーン", "pt": "Zona habitável", "it": "Zona abitabile", "ru": "Зона обитаемости", "ko": "생명가능지대"},
	"radial_velocity_method": {"en": "Radial Velocity", "fr": "Vitesse radiale", "de": "Radialgeschwindigkeit", "es": "Velocidad radial", "ja": "視線速度法", "pt": "Velocidade radial", "it": "Velocità radiale", "ru": "Метод лучевых скоростей", "ko": "시선속도법"},
	"supernova_light_curve": {"en": "Supernova Light Curve", "fr": "Courbe de lumière de supernova", "de": "Supernova-Lichtkurve", "es": "Curva de luz de supernova", "ja": "超新星光度曲線", "pt": "Curva de luz de supernova", "it": "Curva di luce di supernova", "ru": "Кривая блеска сверхновой", "ko": "초신성 광도곡선"},
	"prospect_theory": {"en": "Prospect Theory", "fr": "Théorie des perspectives", "de": "Prospekttheorie", "es": "Teoría prospectiva", "ja": "プロスペクト理論", "pt": "Teoria da perspectiva", "it": "Teoria del prospetto", "ru": "Теория перспектив", "ko": "전망 이론"},
	"probability_weighting": {"en": "Probability Weighting", "fr": "Pondération des probabilités", "de": "Wahrscheinlichkeitsgewichtung", "es": "Ponderación de probabilidad", "ja": "確率加重", "pt": "Ponderação de probabilidade", "it": "Ponderazione delle probabilità", "ru": "Взвешивание вероятностей", "ko": "확률 가중"},
	"loss_aversion": {"en": "Loss Aversion", "fr": "Aversion à la perte", "de": "Verlustaversion", "es": "Aversión a la pérdida", "ja": "損失回避", "pt": "Aversão à perda", "it": "Avversione alla perdita", "ru": "Неприятие потерь", "ko": "손실 회피"},
	"delay_discounting": {"en": "Delay Discounting", "fr": "Escompte temporel", "de": "Zeitdiskontierung", "es": "Descuento temporal", "ja": "遅延割引", "pt": "Desconto temporal", "it": "Sconto temporale", "ru": "Отсроченное дисконтирование", "ko": "지연 할인"},
	"weber_fechner": {"en": "Weber-Fechner Law", "fr": "Loi de Weber-Fechner", "de": "Weber-Fechner-Gesetz", "es": "Ley de Weber-Fechner", "ja": "ウェーバー・フェヒナーの法則", "pt": "Lei de Weber-Fechner", "it": "Legge di Weber-Fechner", "ru": "Закон Вебера-Фехнера", "ko": "베버-페히너 법칙"},
	"stevens_power_law": {"en": "Stevens Power Law", "fr": "Loi de puissance de Stevens", "de": "Stevens-Potenzgesetz", "es": "Ley potencial de Stevens", "ja": "スティーヴンスのべき法則", "pt": "Lei de potência de Stevens", "it": "Legge di potenza di Stevens", "ru": "Степенной закон Стивенса", "ko": "스티븐스 멱법칙"},
	"ebbinghaus_forgetting": {"en": "Ebbinghaus Forgetting", "fr": "Courbe d'Ebbinghaus", "de": "Ebbinghaus-Vergessenskurve", "es": "Curva de olvido de Ebbinghaus", "ja": "エビングハウス忘却曲線", "pt": "Curva de esquecimento de Ebbinghaus", "it": "Curva dell'oblio di Ebbinghaus", "ru": "Кривая забывания Эббингауза", "ko": "에빙하우스 망각 곡선"},
	"learning_curve": {"en": "Learning Curve", "fr": "Courbe d'apprentissage", "de": "Lernkurve", "es": "Curva de aprendizaje", "ja": "学習曲線", "pt": "Curva de aprendizagem", "it": "Curva di apprendimento", "ru": "Кривая обучения", "ko": "학습 곡선"},
	"signal_detection": {"en": "Signal Detection", "fr": "Théorie de détection du signal", "de": "Signalentdeckung", "es": "Detección de señales", "ja": "信号検出理論", "pt": "Detecção de sinal", "it": "Rilevazione del segnale", "ru": "Теория обнаружения сигнала", "ko": "신호 탐지론"},
	"anchoring_effect": {"en": "Anchoring Effect", "fr": "Effet d'ancrage", "de": "Ankereffekt", "es": "Efecto de anclaje", "ja": "アンカリング効果", "pt": "Efeito de ancoragem", "it": "Effetto di ancoraggio", "ru": "Эффект якоря", "ko": "기준점 효과"},
	"cognitive_load": {"en": "Cognitive Load", "fr": "Charge cognitive", "de": "Kognitive Belastung", "es": "Carga cognitiva", "ja": "認知負荷", "pt": "Carga cognitiva", "it": "Carico cognitivo", "ru": "Когнитивная нагрузка", "ko": "인지 부하"},
	"risk_perception": {"en": "Risk Perception", "fr": "Perception du risque", "de": "Risikowahrnehmung", "es": "Percepción del riesgo", "ja": "リスク知覚", "pt": "Percepção de risco", "it": "Percezione del rischio", "ru": "Восприятие риска", "ko": "위험 인식"},
	"framing_effect": {"en": "Framing Effect", "fr": "Effet de cadrage", "de": "Framing-Effekt", "es": "Efecto de encuadre", "ja": "フレーミング効果", "pt": "Efeito de enquadramento", "it": "Effetto framing", "ru": "Эффект фрейминга", "ko": "프레이밍 효과"},
	"stroop_effect": {"en": "Stroop Effect", "fr": "Effet Stroop", "de": "Stroop-Effekt", "es": "Efecto Stroop", "ja": "ストループ効果", "pt": "Efeito Stroop", "it": "Effetto Stroop", "ru": "Эффект Струпа", "ko": "스트룹 효과"},
	"working_memory": {"en": "Working Memory", "fr": "Mémoire de travail", "de": "Arbeitsgedächtnis", "es": "Memoria de trabajo", "ja": "作業記憶", "pt": "Memória de trabalho", "it": "Memoria di lavoro", "ru": "Рабочая память", "ko": "작업 기억"},
	"emotional_contagion": {"en": "Emotional Contagion", "fr": "Contagion émotionnelle", "de": "Emotionale Ansteckung", "es": "Contagio emocional", "ja": "感情伝染", "pt": "Contágio emocional", "it": "Contagio emotivo", "ru": "Эмоциональное заражение", "ko": "정서 전염"},
}
const MODEL_LABELS := {
	"gmat_orbit": "碎片轨道", "nrlmsis": "大气密度", "drag": "大气阻力",
	"hohmann_transfer": "霍曼转移", "rocket_equation": "火箭方程", "entry_heating": "再入气动加热",
	"climate_balance": "辐射平衡", "greenhouse_forcing": "温室效应", "cloud_albedo": "云层反照",
	"enso_recharge": "厄尔尼诺 (ENSO)", "cyclone_mpi": "台风最大强度", "sea_level_rise": "海平面上升",
	"ecosystem_logistic": "种群增长", "lotka_volterra": "捕食者-猎物", "competition_two": "种间竞争",
	"sir_epidemic": "SIR 传染病", "trophic_pyramid": "营养级金字塔",
	"fluid_pipe": "管道流动", "reynolds_number": "雷诺数", "bernoulli_flow": "伯努利方程",
	"boundary_layer": "边界层厚度", "darcy_friction": "沿程摩擦损失", "cylinder_drag": "圆柱绕流",
	"aero_liftdrag": "翼型升阻力", "isa_atmosphere": "标准大气 (ISA)", "induced_drag": "机翼诱导阻力", "mach_number": "马赫数",
	"circuit_rc": "RC 电路", "rl_charge": "RL 电路", "rlc_oscillation": "RLC 振荡",
	"ac_impedance": "交流阻抗", "lowpass_filter": "低通滤波器",
	"kepler_third_law": "开普勒第三定律", "escape_velocity": "逃逸速度",
	"hydrological_cycle": "水循环蒸发", "ocean_acidification": "海洋酸化",
	"island_biogeography": "岛屿生物地理", "metapopulation": "集合种群",
	"stokes_settling": "斯托克斯沉降", "open_channel_flow": "明渠流动",
	"glide_ratio": "滑翔比", "wind_turbine_power": "风力机功率",
	"voltage_divider": "电阻分压器", "diode_iv": "二极管特性",
	"sun_sync_inclination": "太阳同步倾角", "coverage_swath": "对地覆盖", "deorbit_time": "轨道衰减时间",
	"carbon_cycle_box": "碳循环箱模型", "ice_albedo_feedback": "冰反照率反馈", "urban_heat_island": "城市热岛",
	"allee_effect": "阿利效应", "food_chain_3": "三营养级食物链", "shannon_index": "香农多样性指数",
	"couette_flow": "库埃特流", "hydraulic_jump": "水跃", "porous_media": "多孔介质渗流",
	"stall_speed": "失速速度", "propeller_thrust": "螺旋桨推力", "parachute_descent": "降落伞下降", "pitot_static": "皮托管空速",
	"wheatstone_bridge": "惠斯通电桥", "opamp_gain": "运算放大器", "transformer": "理想变压器",
	"species_competition": "物种竞争",
	"ideal_gas_law": "理想气体定律", "carnot_efficiency": "卡诺循环效率", "otto_cycle": "奥托循环",
	"rankine_efficiency": "朗肯循环", "heat_conduction": "傅里叶导热", "newton_cooling": "牛顿冷却定律",
	"stefan_boltzmann": "斯特藩-玻尔兹曼辐射", "entropy_change": "熵变计算", "clausius_clapeyron": "饱和蒸气压",
	"adiabatic_process": "绝热过程", "van_der_waals": "范德瓦尔斯方程", "thermal_expansion": "热膨胀",
	"heat_exchanger_ntu": "换热器效能", "exergy_efficiency": "㶲损失分析", "thermal_resistance": "复合平壁热阻",
	"binomial_distribution": "二项分布", "poisson_distribution": "泊松分布", "normal_distribution": "正态分布",
	"exponential_distribution": "指数分布", "central_limit_theorem": "中心极限定理", "law_of_large_numbers": "大数定律",
	"confidence_interval": "置信区间", "hypothesis_test": "假设检验功效", "monte_carlo_pi": "蒙特卡洛求 π",
	"linear_regression": "一元线性回归", "correlation_coefficient": "皮尔逊相关系数", "chi_square_pdf": "卡方分布",
	"t_distribution": "t 分布", "bayes_theorem": "贝叶斯定理", "random_walk": "随机游走",
	"erdos_renyi_giant": "巨分量相变", "watts_strogatz": "小世界网络", "barabasi_scale_free": "无标度网络",
	"hub_growth": "枢纽增长", "erdos_renyi_connectivity": "连通相变", "sir_on_network": "网络传染病",
	"network_diameter": "网络直径对比", "clustering_coefficient": "聚类系数", "small_world_path": "小世界路径",
	"percolation_transition": "渗流相变", "centrality_measures": "中心性度量", "community_modularity": "社团模块度",
	"network_robustness": "网络鲁棒性", "six_degrees": "六度分隔", "erdos_renyi_degree": "泊松度分布",
	"linear_programming": "线性规划", "transportation_problem": "运输问题", "assignment_problem": "指派问题",
	"queueing_mm1": "M/M/1 排队", "queueing_mmc": "M/M/c 排队", "inventory_eoq": "经济订货批量",
	"newsvendor": "报童模型", "shortest_path": "最短路径", "knapsack": "背包问题",
	"traveling_salesman": "旅行商问题", "critical_path": "关键路径法", "decision_tree": "决策树",
	"markov_chain": "马尔可夫链", "forecasting_moving_avg": "移动平均预测", "game_saddle": "零和博弈",
	"reaction_rate_first": "一级反应动力学", "reaction_rate_second": "二级反应动力学", "arrhenius": "阿伦尼乌斯方程",
	"equilibrium_constant": "范特霍夫平衡常数", "ph_calculation": "pH 计算", "acid_base_titration": "酸碱滴定曲线",
	"buffer_capacity": "缓冲容量", "solubility_product": "溶度积", "partial_pressure": "道尔顿分压定律",
	"lechatelier_equilibrium": "勒夏特列平衡", "electrolysis_faraday": "法拉第电解定律", "nernst_equation": "能斯特方程",
	"michaelis_menten": "米氏酶动力学", "radioactive_decay": "放射性衰变", "combustion_enthalpy": "燃烧焓",
	"coulomb_law": "库仑定律", "electric_field_point": "点电荷电场", "electric_potential": "点电荷电势",
	"parallel_plate_capacitor": "平行板电容", "capacitor_energy": "电容储能", "resistivity_ohm": "电阻定律",
	"lorentz_force": "洛伦兹力", "biot_savart": "毕奥-萨伐尔定律", "solenoid_field": "螺线管磁场",
	"faraday_induction": "法拉第电磁感应", "skin_effect": "趋肤效应", "wave_impedance": "波阻抗",
	"transmission_wavelength": "电磁波波长", "magnetic_dipole": "磁偶极子", "hall_effect": "霍尔效应",
	"snell_law": "斯涅尔折射定律", "critical_angle": "全反射临界角", "lens_equation": "薄透镜方程",
	"magnification": "透镜放大率", "thin_film_interference": "薄膜干涉", "single_slit_diffraction": "单缝衍射",
	"diffraction_grating": "衍射光栅", "young_double_slit": "杨氏双缝干涉", "brewster_angle": "布儒斯特角",
	"fresnel_reflectance": "菲涅尔反射", "optical_fiber_na": "光纤数值孔径", "doppler_shift_light": "光的多普勒效应",
	"planck_curve": "普朗克黑体辐射", "rayleigh_scattering": "瑞利散射", "fabry_perot": "法布里-珀罗干涉",
	"sound_speed": "声速计算", "doppler_effect": "多普勒效应", "sound_pressure_level": "声压级衰减",
	"standing_wave_tube": "开口管共振", "organ_pipe": "闭管共振", "string_frequency": "弦振动频率",
	"wave_intensity": "点声源声强", "acoustic_impedance": "声阻抗", "reverberation_time": "混响时间",
	"helmholtz_resonator": "亥姆霍兹共振器", "beat_frequency": "拍频现象", "decibel_addition": "分贝叠加",
	"threshold_of_hearing": "人耳听阈曲线", "air_attenuation": "空气声衰减", "sonar_echo": "声呐测距",
	"hooke_law": "胡克定律", "axial_deformation": "轴向拉压变形", "beam_bending": "简支梁挠度",
	"cantilever_deflection": "悬臂梁挠度", "buckling_euler": "欧拉压杆屈曲", "shear_stress": "平均剪应力",
	"torsion_shaft": "圆轴扭转", "bending_stress": "弯曲正应力", "mohr_circle": "莫尔圆",
	"pressure_vessel": "薄壁压力容器", "spring_energy": "弹簧弹性势能", "natural_frequency": "固有频率",
	"thermal_stress": "热应力", "fatigue_sn_curve": "疲劳 S-N 曲线", "von_mises_yield": "冯·米塞斯屈服",
	"mixture_density": "混合密度", "composite_modulus": "复合材料模量", "hall_petch": "霍尔-佩奇效应",
	"fick_diffusion": "菲克扩散", "gibbs_phase_rule": "吉布斯相律", "lever_rule": "杠杆定律",
	"crystal_density": "晶体密度", "thermal_diffusivity": "热扩散率", "creep_rate": "蠕变速率",
	"ductile_brittle": "韧脆转变", "oxidation_growth": "氧化膜生长", "intrinsic_carrier": "本征载流子浓度",
	"avrami_transformation": "阿夫拉米相变", "grain_growth": "晶粒长大", "specific_strength": "比强度",
	"step_response_first": "一阶阶跃响应", "impulse_response_first": "一阶脉冲响应", "step_response_second": "二阶阶跃响应",
	"overshoot_vs_damping": "超调量与阻尼比", "pid_controller": "PID 控制", "root_locus": "根轨迹",
	"bode_first": "一阶伯德图", "bode_second": "二阶幅频特性", "nyquist_plot": "奈奎斯特图",
	"stability_margin": "稳定裕度", "lead_compensator": "超前校正", "state_space_sim": "状态空间仿真",
	"lqr_control": "LQR 最优控制", "observer_estimation": "龙伯格观测器", "integral_windup": "积分饱和",
	"sine_waveform": "正弦波形", "fourier_square_wave": "傅里叶合成方波", "fft_spectrum": "FFT 频谱",
	"amplitude_modulation": "幅度调制", "frequency_modulation": "频率调制", "sampling_theorem": "采样定理与混叠",
	"butterworth_filter": "巴特沃斯滤波", "convolution_demo": "卷积演示", "window_functions": "窗函数",
	"cross_correlation": "互相关", "moving_average_fir": "滑动平均滤波", "short_time_energy": "短时能量",
	"noise_filtering": "滤波降噪", "dft_basics": "DFT 基础", "nyquist_alias": "奈奎斯特混叠",
	"quantization_noise": "量化噪声",
	"photoelectric_effect": "光电效应", "de_broglie_wavelength": "德布罗意波长", "uncertainty_principle": "不确定性原理",
	"particle_in_box": "无限深势阱", "hydrogen_spectrum": "氢原子光谱", "wien_displacement": "维恩位移定律",
	"quantum_tunneling": "量子隧穿", "harmonic_oscillator": "量子谐振子", "wave_packet": "波包扩散",
	"harmonic_wavefunction": "谐振子波函数", "hydrogen_wavefunction": "氢原子波函数", "rabi_oscillation": "拉比振荡",
	"bell_correlation": "贝尔关联", "fermi_dirac": "费米-狄拉克分布", "bose_einstein": "玻色-爱因斯坦分布",
	"compton_scattering": "康普顿散射", "zeeman_effect": "塞曼效应", "photon_number_density": "光子数密度",
	"gravity_model": "引力迁移模型", "push_pull_factors": "推拉因素", "urbanization_curve": "城市化 S 曲线",
	"rural_urban_migration": "城乡迁移", "migration_network": "多城市迁移网络", "distance_decay": "距离衰减",
	"chain_migration": "链式迁移", "brain_drain": "人才外流", "refugee_movement": "难民流动",
	"interprovincial_migration": "省际迁移", "age_migration_profile": "年龄迁移率剖面", "step_migration": "阶梯迁移",
	"diaspora_growth": "侨民增长", "return_migration": "回流迁移", "climate_migration": "气候移民",
	"assimilation_model": "移民融入",
	"prisoners_dilemma": "囚徒困境", "mixed_strategy": "混合策略均衡", "chicken_game": "斗鸡博弈",
	"stag_hunt": "猎鹿博弈", "battle_of_sexes": "性别战", "ultimatum_game": "最后通牒博弈",
	"dictator_game": "独裁者博弈", "public_goods_game": "公共品博弈", "iterated_pd": "重复囚徒困境",
	"replicator_dynamics": "复制者动力学", "hawk_dove": "鹰鸽博弈", "coordination_network": "网络协调博弈",
	"auction_first_price": "首价密封拍卖", "auction_second_price": "次价拍卖", "signaling_game": "信号博弈",
	"supply_demand": "供需均衡", "price_elasticity": "价格弹性", "cobweb_model": "蛛网模型",
	"solow_growth": "索洛增长模型", "keynesian_multiplier": "凯恩斯乘数", "is_curve": "IS 曲线",
	"phillips_curve": "菲利普斯曲线", "okun_law": "奥肯定律", "utility_maximization": "效用最大化",
	"indifference_curve": "无差异曲线", "lorenz_curve": "洛伦兹曲线", "compound_interest": "复利计算",
	"net_present_value": "净现值", "cost_curves": "成本曲线", "monopoly_markup": "垄断加成",
	"pigou_tax": "庇古税", "ppp_exchange": "购买力平价",
	"opinion_dynamics": "观点动力学", "threshold_contagion": "阈值传染", "diffusion_of_innovation": "创新扩散",
	"social_influence": "社会从众", "segregation_model": "谢林隔离模型", "network_closure": "网络闭合",
	"status_hierarchy": "地位层级", "collective_action": "集体行动", "rumor_spreading": "谣言传播",
	"cultural_drift": "文化漂移", "trust_game": "信任博弈", "social_mobility": "代际流动",
	"crime_deterrence": "犯罪威慑", "digital_divide": "数字鸿沟", "household_size": "家庭规模",
	"social_capital": "社会资本",
	"greenshields_model": "格林希尔兹模型", "car_following": "跟驰模型", "traffic_fundamental": "交通流基本图",
	"bottleneck_queue": "瓶颈排队", "trip_generation": "出行生成", "modal_split": "方式划分",
	"braess_paradox": "布雷斯悖论", "user_equilibrium": "用户均衡与系统最优", "transit_frequency": "公交发车间隔",
	"congestion_pricing": "拥堵收费", "parking_demand": "停车需求", "pedestrian_flow": "行人流基本图",
	"signal_timing": "信号配时", "accident_risk": "事故风险", "last_mile_logistics": "末端配送",
	"black_scholes": "布莱克-舒尔斯", "option_payoff": "期权损益", "binomial_tree": "二叉树定价",
	"portfolio_frontier": "投资组合前沿", "capm": "资本资产定价模型", "bond_pricing": "债券定价",
	"duration_convexity": "久期与凸性", "annuity_pv": "年金现值", "value_at_risk": "风险价值",
	"sharpe_ratio": "夏普比率", "geometric_brownian": "几何布朗运动", "monte_carlo_option": "蒙特卡洛期权定价",
	"interest_rate_swap": "利率互换", "loan_amortization": "贷款摊销", "dividend_discount": "股利贴现",
	"credit_spread": "信用利差",
	"gutenberg_richter": "古登堡-里希特定律", "richter_energy": "地震能量", "seismic_wave_speed": "地震波速",
	"ocean_floor_subsidence": "海底沉降", "geothermal_gradient": "地温梯度", "groundwater_drawdown": "地下水位降深",
	"soil_erosion": "土壤侵蚀", "chemical_weathering": "化学风化", "atmospheric_lapse": "气温直减率",
	"peak_discharge": "洪峰流量", "glacier_mass_balance": "冰川物质平衡", "isostatic_rebound": "冰后回弹",
	"sediment_transport": "推移质输沙", "aquifer_recharge": "含水层补给", "magma_cooling": "岩浆冷却",
	"isotope_fractionation": "氧同位素分馏",
	"orbital_velocity": "轨道速度", "hill_sphere": "希尔球", "stellar_magnitude": "视星等",
	"parallax_distance": "视差测距", "hr_main_sequence": "主序星关系", "stellar_lifetime": "恒星寿命",
	"schwarzschild_radius": "史瓦西半径", "hubble_law": "哈勃定律", "cosmological_redshift": "宇宙学红移",
	"scale_factor": "宇宙尺度因子", "roche_limit": "洛希极限", "tidal_force": "潮汐力",
	"synodic_period": "会合周期", "habitable_zone": "宜居带", "radial_velocity_method": "视向速度法",
	"supernova_light_curve": "超新星光变曲线",
	"prospect_theory": "前景理论", "probability_weighting": "概率加权", "loss_aversion": "损失厌恶",
	"delay_discounting": "延迟折扣", "weber_fechner": "韦伯-费希纳定律", "stevens_power_law": "史蒂文斯幂定律",
	"ebbinghaus_forgetting": "艾宾浩斯遗忘曲线", "learning_curve": "学习曲线", "signal_detection": "信号检测论",
	"anchoring_effect": "锚定效应", "cognitive_load": "认知负荷", "risk_perception": "风险感知",
	"framing_effect": "框架效应", "stroop_effect": "斯特鲁普效应", "working_memory": "工作记忆容量",
	"emotional_contagion": "情绪传染",
}

const MODEL_DESCS := {
	"gmat_orbit": "轨道推演（GMAT）", "nrlmsis": "高层大气密度", "drag": "大气阻力后处理",
	"hohmann_transfer": "变轨 Δv 计算", "rocket_equation": "火箭速度增量", "entry_heating": "再入驻点热流",
	"kepler_third_law": "周期-高度关系", "escape_velocity": "逃逸速度-高度",
	"climate_balance": "行星辐射平衡温度", "greenhouse_forcing": "CO₂→全球增温", "cloud_albedo": "云量→地表温度",
	"enso_recharge": "厄尔尼诺 3~4 年振荡", "cyclone_mpi": "台风强度上限", "sea_level_rise": "热膨胀海平面上升",
	"hydrological_cycle": "升温→蒸发增强", "ocean_acidification": "CO₂→海水变酸",
	"ecosystem_logistic": "S 型种群增长", "lotka_volterra": "捕食-被捕食振荡", "competition_two": "两物种竞争",
	"sir_epidemic": "传染病传播曲线", "trophic_pyramid": "能量逐级递减",
	"island_biogeography": "物种数-面积关系", "metapopulation": "斑块占据率动态",
	"fluid_pipe": "层流管道流量", "reynolds_number": "层流/湍流判据", "bernoulli_flow": "动压与流速",
	"boundary_layer": "平板边界层厚度", "darcy_friction": "管道沿程损失", "cylinder_drag": "圆柱绕流阻力",
	"stokes_settling": "颗粒沉降速度", "open_channel_flow": "明渠流量-水深",
	"aero_liftdrag": "翼型升力与阻力", "isa_atmosphere": "0~20km 标准大气", "induced_drag": "机翼诱导阻力",
	"mach_number": "马赫数随高度", "glide_ratio": "滑翔性能", "wind_turbine_power": "风机功率-风速",
	"circuit_rc": "电容放电", "rl_charge": "电感电流建立", "rlc_oscillation": "阻尼振荡",
	"ac_impedance": "阻抗随频率", "lowpass_filter": "滤波器频响",
	"voltage_divider": "分压-电阻关系", "diode_iv": "二极管 I-V 曲线",
	"sun_sync_inclination": "太阳同步轨道倾角-高度", "coverage_swath": "覆盖直径-高度", "deorbit_time": "衰减时间估算",
	"carbon_cycle_box": "大气-海洋碳交换", "ice_albedo_feedback": "冰盖-温度反馈", "urban_heat_island": "城市规模→升温",
	"allee_effect": "小种群灭绝风险", "food_chain_3": "植物-食草-捕食", "shannon_index": "群落多样性度量",
	"couette_flow": "两板间速度剖面", "hydraulic_jump": "上下游水深关系", "porous_media": "达西渗流流量",
	"stall_speed": "翼载→失速速度", "propeller_thrust": "推力-速度曲线", "parachute_descent": "终端下降速度", "pitot_static": "动压→空速",
	"wheatstone_bridge": "电桥输出-电阻", "opamp_gain": "增益-反馈电阻", "transformer": "匝比→电压",
	"species_competition": "多物种竞争共存（数量可设）",
	"ideal_gas_law": "压强-体积等温关系", "carnot_efficiency": "热机效率上限", "otto_cycle": "汽油机循环效率",
	"rankine_efficiency": "蒸汽轮机循环", "heat_conduction": "温差→导热量", "newton_cooling": "物体冷却曲线",
	"stefan_boltzmann": "高温辐射功率", "entropy_change": "升温→熵增", "clausius_clapeyron": "温度→蒸气压",
	"adiabatic_process": "绝热压缩/膨胀", "van_der_waals": "真实气体等温线", "thermal_expansion": "升温→伸长量",
	"heat_exchanger_ntu": "效能-NTU 关系", "exergy_efficiency": "传热不可逆损失", "thermal_resistance": "保温层→温降",
	"binomial_distribution": "n 次试验成功次数分布", "poisson_distribution": "稀有事件次数分布", "normal_distribution": "钟形曲线密度",
	"exponential_distribution": "等待时间分布", "central_limit_theorem": "样本均值趋正态", "law_of_large_numbers": "均值收敛到期望",
	"confidence_interval": "区间宽度-样本量", "hypothesis_test": "功效-效应量曲线", "monte_carlo_pi": "随机采样逼近 π",
	"linear_regression": "带噪数据拟合直线", "correlation_coefficient": "噪声→相关性衰减", "chi_square_pdf": "拟合优度分布",
	"t_distribution": "小样本分布", "bayes_theorem": "先验→后验更新", "random_walk": "扩散平均与包络",
	"erdos_renyi_giant": "平均度→巨分量涌现", "watts_strogatz": "高聚类+短路径", "barabasi_scale_free": "幂律度分布",
	"hub_growth": "富者愈富效应", "erdos_renyi_connectivity": "连通概率突变", "sir_on_network": "传播率→感染规模",
	"network_diameter": "五种拓扑对比", "clustering_coefficient": "重连→聚类衰减", "small_world_path": "重连→路径骤降",
	"percolation_transition": "移除边→解体", "centrality_measures": "度与介数关系", "community_modularity": "社团清晰度",
	"network_robustness": "随机故障vs蓄意攻击", "six_degrees": "网络规模→平均路径", "erdos_renyi_degree": "ER 泊松度分布",
	"linear_programming": "资源约束下最优利润", "transportation_problem": "最小化运输成本", "assignment_problem": "最小成本指派",
	"queueing_mm1": "队长与等待时间", "queueing_mmc": "多服务台等待概率", "inventory_eoq": "最优订货批量",
	"newsvendor": "不确定需求订货", "shortest_path": "网格最短路线", "knapsack": "贪心 vs 动态规划",
	"traveling_salesman": "最近邻近似路径", "critical_path": "工期均值与方差", "decision_tree": "最优决策选择",
	"markov_chain": "客户状态演化", "forecasting_moving_avg": "最优窗口搜索", "game_saddle": "鞍点博弈值",
	"reaction_rate_first": "浓度随反应消耗", "reaction_rate_second": "二级反应衰减", "arrhenius": "温度→反应加速",
	"equilibrium_constant": "温度→平衡移动", "ph_calculation": "浓度→酸碱度", "acid_base_titration": "滴定突跃曲线",
	"buffer_capacity": "抗 pH 变化能力", "solubility_product": "Ksp→溶解度", "partial_pressure": "分压-摩尔分数",
	"lechatelier_equilibrium": "浓度→平衡转化率", "electrolysis_faraday": "电量→析出质量", "nernst_equation": "浓度→电势",
	"michaelis_menten": "酶促反应饱和", "radioactive_decay": "半衰期衰减曲线", "combustion_enthalpy": "碳链→放热量",
	"coulomb_law": "电荷间作用力", "electric_field_point": "场强-距离衰减", "electric_potential": "电势-距离衰减",
	"parallel_plate_capacitor": "板间距→电容", "capacitor_energy": "电压→储能", "resistivity_ohm": "导体长度→电阻",
	"lorentz_force": "角度→磁力", "biot_savart": "载流导线磁场", "solenoid_field": "电流→线圈磁场",
	"faraday_induction": "发电机交流输出", "skin_effect": "频率→趋肤深度", "wave_impedance": "介质→波阻抗",
	"transmission_wavelength": "频率→波长", "magnetic_dipole": "偶极场衰减", "hall_effect": "磁场→霍尔电压",
	"snell_law": "入射角→折射角", "critical_angle": "全反射条件", "lens_equation": "物距→像距",
	"magnification": "物距→放大率", "thin_film_interference": "膜厚→反射率振荡", "single_slit_diffraction": "衍射强度分布",
	"diffraction_grating": "多缝锐利主极大", "young_double_slit": "等间距干涉条纹", "brewster_angle": "偏振起偏角",
	"fresnel_reflectance": "s/p 偏振反射", "optical_fiber_na": "包层→接收能力", "doppler_shift_light": "运动→波长偏移",
	"planck_curve": "黑体光谱分布", "rayleigh_scattering": "天空为何是蓝色", "fabry_perot": "高精细度透过峰",
	"sound_speed": "温度→声速", "doppler_effect": "运动→频率偏移", "sound_pressure_level": "距离→衰减",
	"standing_wave_tube": "谐波序列", "organ_pipe": "闭管奇次谐波", "string_frequency": "弦长→音高",
	"wave_intensity": "球面波扩散", "acoustic_impedance": "介质→声阻抗", "reverberation_time": "房间吸声→混响",
	"helmholtz_resonator": "瓶口共振频率", "beat_frequency": "两波叠加拍振", "decibel_addition": "多声源叠加",
	"threshold_of_hearing": "人耳最敏感频段", "air_attenuation": "高频衰减更快", "sonar_echo": "回波→距离",
	"hooke_law": "应力-应变线性关系", "axial_deformation": "载荷→伸长量", "beam_bending": "载荷→跨中挠度",
	"cantilever_deflection": "梁长→端部挠度", "buckling_euler": "长杆失稳载荷", "shear_stress": "剪力→剪应力",
	"torsion_shaft": "扭矩→扭转角", "bending_stress": "弯矩→正应力", "mohr_circle": "任意截面应力",
	"pressure_vessel": "内压→环向/轴向应力", "spring_energy": "位移→储能", "natural_frequency": "质量→固有频率",
	"thermal_stress": "温差→热应力", "fatigue_sn_curve": "应力幅→疲劳寿命", "von_mises_yield": "等效应力判据",
	"mixture_density": "组分比例→密度", "composite_modulus": "纤维分数→模量界限", "hall_petch": "细晶强化",
	"fick_diffusion": "浓度分布曲线", "gibbs_phase_rule": "相数→自由度", "lever_rule": "两相相对含量",
	"crystal_density": "晶胞参数→密度", "thermal_diffusivity": "导热→热扩散", "creep_rate": "高温应力→蠕变",
	"ductile_brittle": "韧脆转变曲线", "oxidation_growth": "抛物线氧化规律", "intrinsic_carrier": "温度→载流子",
	"avrami_transformation": "S 型相变曲线", "grain_growth": "晶粒粗化", "specific_strength": "轻质高强判据",
	"step_response_first": "指数趋近目标", "impulse_response_first": "指数衰减脉冲", "step_response_second": "振荡收敛曲线",
	"overshoot_vs_damping": "阻尼→超调量", "pid_controller": "调参看闭环性能", "root_locus": "极点随增益移动",
	"bode_first": "幅频+相频曲线", "bode_second": "共振峰", "nyquist_plot": "复平面轨迹",
	"stability_margin": "增益→相位裕度", "lead_compensator": "α→最大相位", "state_space_sim": "状态演化",
	"lqr_control": "最优反馈镇定", "observer_estimation": "估计收敛到真值", "integral_windup": "抗饱和对比",
	"sine_waveform": "基本周期信号", "fourier_square_wave": "谐波叠加成方波", "fft_spectrum": "双音频谱峰",
	"amplitude_modulation": "载波+包络", "frequency_modulation": "调频波形", "sampling_theorem": "混叠折叠现象",
	"butterworth_filter": "低通幅频特性", "convolution_demo": "矩形自卷积→三角", "window_functions": "三种窗形状",
	"cross_correlation": "相关峰定位延迟", "moving_average_fir": "平滑去噪对比", "short_time_energy": "包络能量",
	"noise_filtering": "最优窗口搜索", "dft_basics": "正弦频谱峰值", "nyquist_alias": "折叠频率",
	"quantization_noise": "位数→信噪比",
	"photoelectric_effect": "频率→光电子动能", "de_broglie_wavelength": "物质波波长", "uncertainty_principle": "ΔxΔp 下限",
	"particle_in_box": "能级平方规律", "hydrogen_spectrum": "巴耳末系谱线", "wien_displacement": "温度→峰值波长",
	"quantum_tunneling": "势垒→透射概率", "harmonic_oscillator": "等间距能级", "wave_packet": "波包随时间变宽",
	"harmonic_wavefunction": "|ψn|² 概率密度", "hydrogen_wavefunction": "径向概率分布", "rabi_oscillation": "态概率翻转",
	"bell_correlation": "量子纠缠关联", "fermi_dirac": "电子占据率", "bose_einstein": "玻色子占据数",
	"compton_scattering": "散射角→波长偏移", "zeeman_effect": "磁场→能级劈裂", "photon_number_density": "T³ 规律",
	"gravity_model": "人口×距离→迁移流", "push_pull_factors": "收入差距→迁移动机", "urbanization_curve": "S 型城市化进程",
	"rural_urban_migration": "城乡人口此消彼长", "migration_network": "5 城引力流再分布", "distance_decay": "距离越远迁移越少",
	"chain_migration": "亲友带动加速", "brain_drain": "高技能人才流失", "refugee_movement": "危机→跨境难民",
	"interprovincial_migration": "GDP→净迁入率", "age_migration_profile": "青年迁移高峰", "step_migration": "逐级向上迁移",
	"diaspora_growth": "海外侨民 logistic 增长", "return_migration": "在外越久回流越少", "climate_migration": "海平面→移民",
	"assimilation_model": "融入指数趋近 1",
	"prisoners_dilemma": "背叛诱惑→均衡", "mixed_strategy": "均衡概率随收益", "chicken_game": "强硬/示弱均衡",
	"stag_hunt": "信任风险协调", "battle_of_sexes": "偏好冲突协调", "ultimatum_game": "公平与最优出价",
	"dictator_game": "利他→捐赠", "public_goods_game": "搭便车问题", "iterated_pd": "策略锦标赛",
	"replicator_dynamics": "合作演化", "hawk_dove": "冲突成本→鹰比例", "coordination_network": "网络协调演化",
	"auction_first_price": "竞拍者→压价", "auction_second_price": "真实报价最优", "signaling_game": "教育信号分离",
	"supply_demand": "供需交点均衡", "price_elasticity": "弹性对比曲线", "cobweb_model": "价格蛛网振荡",
	"solow_growth": "资本积累至稳态", "keynesian_multiplier": "MPC→乘数效应", "is_curve": "利率→产出",
	"phillips_curve": "通胀-失业权衡", "okun_law": "增长与就业", "utility_maximization": "最优消费组合",
	"indifference_curve": "等效用组合", "lorenz_curve": "收入不平等度量", "compound_interest": "复利威力",
	"net_present_value": "折现率→NPV", "cost_curves": "TC/AC/MC 关系", "monopoly_markup": "弹性→定价权",
	"pigou_tax": "外部性内部化", "ppp_exchange": "一价定律汇率",
	"opinion_dynamics": "观点分歧收敛", "threshold_contagion": "集体行为爆发", "diffusion_of_innovation": "S 型采纳曲线",
	"social_influence": "从众效应", "segregation_model": "偏好→自发隔离", "network_closure": "朋友的朋友",
	"status_hierarchy": "幂律地位分布", "collective_action": "规模→参与", "rumor_spreading": "谣言扩散",
	"cultural_drift": "多样性趋于同质", "trust_game": "信任与回报", "social_mobility": "阶层分布演化",
	"crime_deterrence": "惩罚→犯罪率", "digital_divide": "收入→网络普及", "household_size": "城市化→家庭变小",
	"social_capital": "网络密度→合作",
	"greenshields_model": "速度-密度-流量关系", "car_following": "前车刹车跟驰反应", "traffic_fundamental": "自由流与拥堵支",
	"bottleneck_queue": "排队增长", "trip_generation": "人口→出行量", "modal_split": "时间差→分担率",
	"braess_paradox": "加路反而更堵", "user_equilibrium": "个体理性 vs 全局最优", "transit_frequency": "间隔→等待时间",
	"congestion_pricing": "需求→最优收费", "parking_demand": "出行率→车位", "pedestrian_flow": "密度→步速",
	"signal_timing": "流量→最优周期", "accident_risk": "速度→风险幂律", "last_mile_logistics": "密度→单件成本",
	"black_scholes": "股价→期权价", "option_payoff": "到期损益图", "binomial_tree": "步数→收敛",
	"portfolio_frontier": "风险收益权衡", "capm": "证券市场线", "bond_pricing": "收益率→价格",
	"duration_convexity": "近似 vs 精确价格", "annuity_pv": "利率→现值", "value_at_risk": "置信度→VaR",
	"sharpe_ratio": "最优配置权重", "geometric_brownian": "模拟股价路径", "monte_carlo_option": "收敛到解析价",
	"interest_rate_swap": "浮动利率→互换价值", "loan_amortization": "等额本息余额", "dividend_discount": "增长→股价",
	"credit_spread": "违约概率→利差",
	"gutenberg_richter": "震级-频度幂律", "richter_energy": "震级→能量", "seismic_wave_speed": "密度→波速",
	"ocean_floor_subsidence": "洋壳年龄→深度", "geothermal_gradient": "深度→地温", "groundwater_drawdown": "距离→降深",
	"soil_erosion": "坡度→侵蚀", "chemical_weathering": "温度→风化", "atmospheric_lapse": "海拔→气温",
	"peak_discharge": "流域→洪峰", "glacier_mass_balance": "海拔→消融/积累", "isostatic_rebound": "冰退→地表回升",
	"sediment_transport": "流速→输沙率", "aquifer_recharge": "降雨→补给", "magma_cooling": "厚度→冷却时间",
	"isotope_fractionation": "温度→δ¹⁸O 古温度计",
	"orbital_velocity": "半径→轨道速度", "hill_sphere": "质量比→引力范围", "stellar_magnitude": "距离→视星等",
	"parallax_distance": "视差→距离", "hr_main_sequence": "温度→光度", "stellar_lifetime": "质量→寿命",
	"schwarzschild_radius": "质量→黑洞半径", "hubble_law": "距离→退行速度", "cosmological_redshift": "速度→红移",
	"scale_factor": "宇宙膨胀", "roche_limit": "密度比→解体距离", "tidal_force": "1/r³ 衰减",
	"synodic_period": "行星会合", "habitable_zone": "光度→宜居带", "radial_velocity_method": "行星质量→信号",
	"supernova_light_curve": "爆发→衰减",
	"prospect_theory": "S 形价值函数", "probability_weighting": "小概率高估", "loss_aversion": "损失比收益更痛",
	"delay_discounting": "即时满足偏好", "weber_fechner": "对数感知", "stevens_power_law": "幂律感知",
	"ebbinghaus_forgetting": "记忆指数衰退", "learning_curve": "练习→提升", "signal_detection": "ROC 曲线",
	"anchoring_effect": "锚点拉偏估计", "cognitive_load": "超载→绩效下降", "risk_perception": "感知风险偏差",
	"framing_effect": "表述影响选择", "stroop_effect": "干扰→反应变慢", "working_memory": "7±2 容量",
	"emotional_contagion": "情绪扩散",
}

const FALLBACK_INPUTS := {
	"gmat_orbit": {
		"altitude_km": {"unit": "公里", "default": 450.0, "min": 100.0, "max": 40000.0},
		"inclination_deg": {"unit": "度", "default": 97.6, "min": 0.0, "max": 180.0},
		"epoch": {"unit": "ISO8601 UTC", "default": "2026-12-03T00:00:00Z"},
		"duration_days": {"unit": "天", "default": 1.0, "min": 0.01, "max": 30.0},
	},
	"nrlmsis": {
		"f107": {"unit": "sfu", "default": 180.0, "min": 50.0, "max": 300.0},
		"f107a": {"unit": "sfu", "default": 175.0, "min": 50.0, "max": 300.0},
		"ap": {"unit": "nT", "default": 10.0, "min": 0.0, "max": 400.0},
	},
	"drag": {
		"drag_coefficient": {"unit": "无量纲", "default": 2.2, "min": 0.1, "max": 5.0},
		"area_to_mass": {"unit": "平方米/千克", "default": 0.02, "min": 0.0001, "max": 1.0},
	},
	"climate_balance": {
		"solar_constant": {"unit": "W/m²", "default": 1361.0, "min": 1200.0, "max": 1500.0},
		"albedo_min": {"unit": "无量纲", "default": 0.1, "min": 0.0, "max": 0.6},
		"albedo_max": {"unit": "无量纲", "default": 0.7, "min": 0.4, "max": 1.0},
		"greenhouse_forcing": {"unit": "W/m²", "default": 150.0, "min": 0.0, "max": 500.0},
	},
	"ecosystem_logistic": {
		"growth_rate": {"unit": "1/天", "default": 0.15, "min": 0.01, "max": 1.0},
		"carrying_capacity": {"unit": "只", "default": 1000.0, "min": 10.0, "max": 100000.0},
		"initial_population": {"unit": "只", "default": 50.0, "min": 1.0, "max": 10000.0},
		"days": {"unit": "天", "default": 100.0, "min": 5.0, "max": 1000.0},
	},
	"fluid_pipe": {
		"pressure_drop": {"unit": "Pa", "default": 100000.0, "min": 1000.0, "max": 10000000.0},
		"pipe_length": {"unit": "m", "default": 100.0, "min": 1.0, "max": 10000.0},
		"viscosity": {"unit": "Pa·s", "default": 0.001, "min": 0.0001, "max": 1.0},
		"diameter_min": {"unit": "m", "default": 0.01, "min": 0.001, "max": 0.1},
		"diameter_max": {"unit": "m", "default": 0.2, "min": 0.05, "max": 1.0},
	},
	"aero_liftdrag": {
		"air_density": {"unit": "kg/m³", "default": 1.225, "min": 0.01, "max": 2.0},
		"airspeed": {"unit": "m/s", "default": 60.0, "min": 5.0, "max": 300.0},
		"wing_area": {"unit": "m²", "default": 20.0, "min": 1.0, "max": 500.0},
		"lift_slope": {"unit": "1/度", "default": 0.1, "min": 0.02, "max": 0.15},
		"zero_lift_cd": {"unit": "无量纲", "default": 0.02, "min": 0.001, "max": 0.1},
	},
	"circuit_rc": {
		"resistance": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
		"capacitance": {"unit": "法拉", "default": 0.0001, "min": 1e-06, "max": 0.01},
		"initial_voltage": {"unit": "伏特", "default": 12.0, "min": 0.1, "max": 1000.0},
		"duration_s": {"unit": "秒", "default": 1.0, "min": 0.01, "max": 100.0},
	},
	"hohmann_transfer": {
		"start_altitude_km": {"unit": "公里", "default": 400.0, "min": 100.0, "max": 10000.0},
		"target_alt_min_km": {"unit": "公里", "default": 500.0, "min": 200.0, "max": 20000.0},
		"target_alt_max_km": {"unit": "公里", "default": 36000.0, "min": 1000.0, "max": 100000.0},
	},
	"rocket_equation": {
		"specific_impulse_s": {"unit": "秒", "default": 300.0, "min": 100.0, "max": 1000.0},
		"mass_ratio_min": {"unit": "无量纲", "default": 2.0, "min": 1.1, "max": 10.0},
		"mass_ratio_max": {"unit": "无量纲", "default": 30.0, "min": 2.0, "max": 100.0},
	},
	"entry_heating": {
		"velocity_km_s": {"unit": "公里/秒", "default": 7.8, "min": 3.0, "max": 12.0},
		"nose_radius_m": {"unit": "米", "default": 0.5, "min": 0.05, "max": 5.0},
		"alt_min_km": {"unit": "公里", "default": 60.0, "min": 30.0, "max": 100.0},
		"alt_max_km": {"unit": "公里", "default": 110.0, "min": 60.0, "max": 150.0},
	},
	"greenhouse_forcing": {
		"co2_min_ppm": {"unit": "ppm", "default": 280.0, "min": 100.0, "max": 400.0},
		"co2_max_ppm": {"unit": "ppm", "default": 1200.0, "min": 400.0, "max": 5000.0},
		"climate_sensitivity_K": {"unit": "开尔文", "default": 3.0, "min": 1.0, "max": 6.0},
	},
	"cloud_albedo": {
		"solar_constant": {"unit": "W/m²", "default": 1361.0, "min": 1200.0, "max": 1500.0},
		"cloud_albedo": {"unit": "无量纲", "default": 0.55, "min": 0.2, "max": 0.9},
		"ground_albedo": {"unit": "无量纲", "default": 0.1, "min": 0.0, "max": 0.4},
		"greenhouse_forcing": {"unit": "W/m²", "default": 150.0, "min": 0.0, "max": 500.0},
	},
	"enso_recharge": {
		"growth_rate": {"unit": "1/月", "default": 0.05, "min": 0.0, "max": 0.2},
		"coupling": {"unit": "1/月", "default": 0.17, "min": 0.0, "max": 0.5},
		"feedback": {"unit": "1/月", "default": -0.1, "min": -0.5, "max": 0.0},
		"damping": {"unit": "1/月", "default": -0.05, "min": -0.2, "max": 0.0},
		"months": {"unit": "月", "default": 240.0, "min": 24.0, "max": 600.0},
	},
	"cyclone_mpi": {
		"sst_min_C": {"unit": "摄氏度", "default": 26.0, "min": 20.0, "max": 30.0},
		"sst_max_C": {"unit": "摄氏度", "default": 32.0, "min": 26.0, "max": 35.0},
		"relative_humidity": {"unit": "无量纲", "default": 0.8, "min": 0.3, "max": 1.0},
		"outflow_temp_K": {"unit": "开尔文", "default": 200.0, "min": 180.0, "max": 230.0},
		"ck_cd_ratio": {"unit": "无量纲", "default": 0.8, "min": 0.3, "max": 1.5},
	},
	"sea_level_rise": {
		"warming_max_K": {"unit": "开尔文", "default": 5.0, "min": 0.5, "max": 10.0},
		"ocean_depth_m": {"unit": "米", "default": 3700.0, "min": 100.0, "max": 11000.0},
		"expansion_coeff": {"unit": "1/K", "default": 0.000214, "min": 0.00005, "max": 0.0005},
	},
	"lotka_volterra": {
		"prey_growth": {"unit": "1/月", "default": 0.1, "min": 0.01, "max": 0.5},
		"predation": {"unit": "1/月", "default": 0.02, "min": 0.001, "max": 0.1},
		"predator_efficiency": {"unit": "1/月", "default": 0.01, "min": 0.001, "max": 0.05},
		"predator_death": {"unit": "1/月", "default": 0.1, "min": 0.01, "max": 0.5},
		"prey0": {"unit": "只", "default": 40.0, "min": 1.0, "max": 1000.0},
		"predator0": {"unit": "只", "default": 9.0, "min": 1.0, "max": 500.0},
		"months": {"unit": "月", "default": 200.0, "min": 12.0, "max": 600.0},
	},
	"competition_two": {
		"r1": {"unit": "1/月", "default": 0.5, "min": 0.05, "max": 2.0},
		"r2": {"unit": "1/月", "default": 0.4, "min": 0.05, "max": 2.0},
		"k1": {"unit": "只", "default": 100.0, "min": 10.0, "max": 10000.0},
		"k2": {"unit": "只", "default": 80.0, "min": 10.0, "max": 10000.0},
		"competition_1_on_2": {"unit": "无量纲", "default": 0.6, "min": 0.0, "max": 2.0},
		"competition_2_on_1": {"unit": "无量纲", "default": 0.7, "min": 0.0, "max": 2.0},
		"months": {"unit": "月", "default": 60.0, "min": 6.0, "max": 300.0},
	},
	"sir_epidemic": {
		"beta": {"unit": "1/天", "default": 0.3, "min": 0.01, "max": 1.0},
		"gamma": {"unit": "1/天", "default": 0.1, "min": 0.01, "max": 0.5},
		"population": {"unit": "人", "default": 10000.0, "min": 100.0, "max": 10000000.0},
		"initial_infected": {"unit": "人", "default": 10.0, "min": 1.0, "max": 100000.0},
		"days": {"unit": "天", "default": 150.0, "min": 10.0, "max": 1000.0},
	},
	"trophic_pyramid": {
		"levels": {"unit": "级", "default": 6.0, "min": 2.0, "max": 10.0},
		"base_energy_kj": {"unit": "千焦", "default": 10000.0, "min": 100.0, "max": 1000000.0},
		"transfer_efficiency": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 0.3},
	},
	"reynolds_number": {
		"density": {"unit": "kg/m³", "default": 998.0, "min": 1.0, "max": 2000.0},
		"diameter_m": {"unit": "米", "default": 0.05, "min": 0.001, "max": 1.0},
		"viscosity": {"unit": "Pa·s", "default": 0.001, "min": 0.00001, "max": 1.0},
		"velocity_min": {"unit": "m/s", "default": 0.01, "min": 0.0, "max": 1.0},
		"velocity_max": {"unit": "m/s", "default": 2.0, "min": 0.1, "max": 100.0},
	},
	"bernoulli_flow": {
		"density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2000.0},
		"velocity_min": {"unit": "m/s", "default": 5.0, "min": 0.0, "max": 50.0},
		"velocity_max": {"unit": "m/s", "default": 100.0, "min": 10.0, "max": 500.0},
	},
	"boundary_layer": {
		"free_stream_m_s": {"unit": "m/s", "default": 10.0, "min": 0.5, "max": 200.0},
		"kinematic_viscosity": {"unit": "m²/s", "default": 1.5e-5, "min": 1e-6, "max": 1e-4},
		"plate_length_m": {"unit": "米", "default": 2.0, "min": 0.1, "max": 20.0},
	},
	"darcy_friction": {
		"pipe_length_m": {"unit": "米", "default": 100.0, "min": 1.0, "max": 10000.0},
		"diameter_m": {"unit": "米", "default": 0.1, "min": 0.01, "max": 1.0},
		"roughness_m": {"unit": "米", "default": 0.00015, "min": 0.000001, "max": 0.01},
		"density": {"unit": "kg/m³", "default": 998.0, "min": 1.0, "max": 2000.0},
		"viscosity": {"unit": "Pa·s", "default": 0.001, "min": 0.00001, "max": 1.0},
		"velocity_min": {"unit": "m/s", "default": 0.1, "min": 0.01, "max": 1.0},
		"velocity_max": {"unit": "m/s", "default": 5.0, "min": 0.5, "max": 50.0},
	},
	"cylinder_drag": {
		"diameter_m": {"unit": "米", "default": 0.1, "min": 0.01, "max": 2.0},
		"density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2000.0},
		"viscosity": {"unit": "Pa·s", "default": 1.8e-5, "min": 1e-6, "max": 1e-3},
		"velocity_min": {"unit": "m/s", "default": 0.1, "min": 0.01, "max": 5.0},
		"velocity_max": {"unit": "m/s", "default": 40.0, "min": 1.0, "max": 200.0},
	},
	"isa_atmosphere": {
		"altitude_max_km": {"unit": "公里", "default": 20.0, "min": 1.0, "max": 50.0},
	},
	"induced_drag": {
		"density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2.0},
		"airspeed": {"unit": "m/s", "default": 60.0, "min": 5.0, "max": 300.0},
		"wing_area": {"unit": "m²", "default": 20.0, "min": 1.0, "max": 500.0},
		"aspect_ratio": {"unit": "无量纲", "default": 8.0, "min": 2.0, "max": 20.0},
		"oswald_efficiency": {"unit": "无量纲", "default": 0.8, "min": 0.5, "max": 1.0},
		"cl_min": {"unit": "无量纲", "default": 0.0, "min": -0.5, "max": 0.5},
		"cl_max": {"unit": "无量纲", "default": 1.2, "min": 0.5, "max": 2.0},
	},
	"mach_number": {
		"true_airspeed_m_s": {"unit": "m/s", "default": 250.0, "min": 50.0, "max": 1000.0},
		"altitude_max_km": {"unit": "公里", "default": 20.0, "min": 1.0, "max": 50.0},
	},
	"rl_charge": {
		"voltage_V": {"unit": "伏特", "default": 12.0, "min": 0.1, "max": 1000.0},
		"resistance": {"unit": "欧姆", "default": 100.0, "min": 1.0, "max": 1000000.0},
		"inductance_H": {"unit": "亨利", "default": 0.5, "min": 1e-4, "max": 10.0},
		"duration_s": {"unit": "秒", "default": 0.05, "min": 0.001, "max": 10.0},
	},
	"rlc_oscillation": {
		"voltage_V": {"unit": "伏特", "default": 12.0, "min": 0.1, "max": 1000.0},
		"resistance": {"unit": "欧姆", "default": 20.0, "min": 0.1, "max": 10000.0},
		"inductance_H": {"unit": "亨利", "default": 0.1, "min": 1e-4, "max": 10.0},
		"capacitance_F": {"unit": "法拉", "default": 1e-5, "min": 1e-9, "max": 0.01},
		"duration_s": {"unit": "秒", "default": 0.02, "min": 0.001, "max": 1.0},
	},
	"ac_impedance": {
		"resistance": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
		"capacitance_F": {"unit": "法拉", "default": 1e-6, "min": 1e-9, "max": 0.01},
		"freq_min_hz": {"unit": "赫兹", "default": 10.0, "min": 1.0, "max": 1000.0},
		"freq_max_hz": {"unit": "赫兹", "default": 100000.0, "min": 1000.0, "max": 1000000.0},
	},
	"lowpass_filter": {
		"resistance": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
		"capacitance_F": {"unit": "法拉", "default": 1e-6, "min": 1e-9, "max": 0.01},
		"freq_min_hz": {"unit": "赫兹", "default": 10.0, "min": 1.0, "max": 1000.0},
		"freq_max_hz": {"unit": "赫兹", "default": 100000.0, "min": 1000.0, "max": 1000000.0},
	},
	"kepler_third_law": {
		"alt_min_km": {"unit": "公里", "default": 200.0, "min": 100.0, "max": 1000.0},
		"alt_max_km": {"unit": "公里", "default": 40000.0, "min": 1000.0, "max": 100000.0},
	},
	"escape_velocity": {
		"alt_min_km": {"unit": "公里", "default": 0.0, "min": 0.0, "max": 1000.0},
		"alt_max_km": {"unit": "公里", "default": 100000.0, "min": 1000.0, "max": 400000.0},
	},
	"hydrological_cycle": {
		"warming_max_K": {"unit": "开尔文", "default": 4.0, "min": 0.5, "max": 10.0},
		"base_evaporation": {"unit": "%", "default": 100.0, "min": 10.0, "max": 500.0},
		"evap_rate_per_k": {"unit": "1/K", "default": 0.07, "min": 0.01, "max": 0.2},
	},
	"ocean_acidification": {
		"co2_min_ppm": {"unit": "ppm", "default": 280.0, "min": 100.0, "max": 400.0},
		"co2_max_ppm": {"unit": "ppm", "default": 1200.0, "min": 400.0, "max": 5000.0},
		"ph_reference": {"unit": "pH", "default": 8.15, "min": 7.0, "max": 9.0},
		"ph_sensitivity": {"unit": "pH/ppm", "default": 0.002, "min": 0.0001, "max": 0.01},
	},
	"island_biogeography": {
		"area_min_km2": {"unit": "平方公里", "default": 1.0, "min": 0.01, "max": 100.0},
		"area_max_km2": {"unit": "平方公里", "default": 100000.0, "min": 100.0, "max": 10000000.0},
		"constant_c": {"unit": "无量纲", "default": 10.0, "min": 1.0, "max": 100.0},
		"exponent_z": {"unit": "无量纲", "default": 0.3, "min": 0.05, "max": 0.5},
	},
	"metapopulation": {
		"colonization_rate": {"unit": "1/月", "default": 0.4, "min": 0.05, "max": 1.0},
		"extinction_rate": {"unit": "1/月", "default": 0.15, "min": 0.01, "max": 0.5},
		"initial_occupancy": {"unit": "无量纲", "default": 0.05, "min": 0.001, "max": 1.0},
		"months": {"unit": "月", "default": 60.0, "min": 6.0, "max": 300.0},
	},
	"stokes_settling": {
		"diameter_min_mm": {"unit": "毫米", "default": 0.001, "min": 0.0001, "max": 0.01},
		"diameter_max_mm": {"unit": "毫米", "default": 1.0, "min": 0.01, "max": 5.0},
		"particle_density": {"unit": "kg/m³", "default": 2650.0, "min": 1000.0, "max": 20000.0},
		"fluid_density": {"unit": "kg/m³", "default": 998.0, "min": 1.0, "max": 2000.0},
		"viscosity": {"unit": "Pa·s", "default": 0.001, "min": 0.00001, "max": 1.0},
	},
	"open_channel_flow": {
		"channel_width_m": {"unit": "米", "default": 5.0, "min": 0.5, "max": 100.0},
		"channel_slope": {"unit": "无量纲", "default": 0.001, "min": 0.0001, "max": 0.1},
		"manning_n": {"unit": "无量纲", "default": 0.03, "min": 0.01, "max": 0.1},
		"depth_max_m": {"unit": "米", "default": 3.0, "min": 0.2, "max": 20.0},
	},
	"glide_ratio": {
		"zero_lift_cd": {"unit": "无量纲", "default": 0.02, "min": 0.001, "max": 0.1},
		"aspect_ratio": {"unit": "无量纲", "default": 8.0, "min": 2.0, "max": 20.0},
		"oswald_efficiency": {"unit": "无量纲", "default": 0.8, "min": 0.5, "max": 1.0},
		"cl_min": {"unit": "无量纲", "default": 0.1, "min": 0.0, "max": 0.5},
		"cl_max": {"unit": "无量纲", "default": 1.5, "min": 0.5, "max": 2.0},
	},
	"wind_turbine_power": {
		"rotor_radius_m": {"unit": "米", "default": 30.0, "min": 1.0, "max": 100.0},
		"air_density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2.0},
		"power_coefficient": {"unit": "无量纲", "default": 0.45, "min": 0.1, "max": 0.593},
		"wind_min_m_s": {"unit": "m/s", "default": 3.0, "min": 0.0, "max": 10.0},
		"wind_max_m_s": {"unit": "m/s", "default": 25.0, "min": 10.0, "max": 50.0},
	},
	"voltage_divider": {
		"input_voltage_V": {"unit": "伏特", "default": 12.0, "min": 0.1, "max": 1000.0},
		"r1_ohm": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
		"r2_min_ohm": {"unit": "欧姆", "default": 100.0, "min": 1.0, "max": 100000.0},
		"r2_max_ohm": {"unit": "欧姆", "default": 10000.0, "min": 100.0, "max": 10000000.0},
	},
	"diode_iv": {
		"saturation_current_A": {"unit": "安培", "default": 1e-12, "min": 1e-15, "max": 1e-6},
		"ideality_factor": {"unit": "无量纲", "default": 1.5, "min": 1.0, "max": 2.5},
		"temperature_C": {"unit": "摄氏度", "default": 25.0, "min": -50.0, "max": 150.0},
		"voltage_min_V": {"unit": "伏特", "default": -0.5, "min": -2.0, "max": 0.0},
		"voltage_max_V": {"unit": "伏特", "default": 1.2, "min": 0.5, "max": 2.0},
	},
	"sun_sync_inclination": {
		"alt_min_km": {"unit": "公里", "default": 300.0, "min": 200.0, "max": 1000.0},
		"alt_max_km": {"unit": "公里", "default": 2000.0, "min": 500.0, "max": 5000.0},
	},
	"coverage_swath": {
		"alt_min_km": {"unit": "公里", "default": 200.0, "min": 100.0, "max": 1000.0},
		"alt_max_km": {"unit": "公里", "default": 40000.0, "min": 1000.0, "max": 100000.0},
	},
	"deorbit_time": {
		"altitude_km": {"unit": "公里", "default": 450.0, "min": 150.0, "max": 1000.0},
		"area_to_mass": {"unit": "平方米/千克", "default": 0.02, "min": 0.0001, "max": 1.0},
		"drag_coefficient": {"unit": "无量纲", "default": 2.2, "min": 0.5, "max": 5.0},
		"altitude_drop_km": {"unit": "公里", "default": 200.0, "min": 10.0, "max": 500.0},
	},
	"carbon_cycle_box": {
		"emissions_gtc_yr": {"unit": "GtC/年", "default": 10.0, "min": 0.0, "max": 50.0},
		"air_to_surface": {"unit": "1/年", "default": 0.12, "min": 0.01, "max": 0.5},
		"surface_to_air": {"unit": "1/年", "default": 0.10, "min": 0.01, "max": 0.5},
		"surface_to_deep": {"unit": "1/年", "default": 0.05, "min": 0.01, "max": 0.2},
		"deep_to_surface": {"unit": "1/年", "default": 0.02, "min": 0.001, "max": 0.1},
		"years": {"unit": "年", "default": 100.0, "min": 10.0, "max": 500.0},
	},
	"ice_albedo_feedback": {
		"solar_min": {"unit": "W/m²", "default": 1100.0, "min": 900.0, "max": 1300.0},
		"solar_max": {"unit": "W/m²", "default": 1500.0, "min": 1200.0, "max": 1800.0},
		"ice_albedo": {"unit": "无量纲", "default": 0.6, "min": 0.3, "max": 0.9},
		"water_albedo": {"unit": "无量纲", "default": 0.1, "min": 0.0, "max": 0.4},
		"transition_temp_K": {"unit": "开尔文", "default": 273.0, "min": 260.0, "max": 280.0},
		"transition_width_K": {"unit": "开尔文", "default": 8.0, "min": 1.0, "max": 20.0},
		"greenhouse_forcing": {"unit": "W/m²", "default": 150.0, "min": 0.0, "max": 500.0},
	},
	"urban_heat_island": {
		"population_min": {"unit": "人", "default": 1000.0, "min": 100.0, "max": 100000.0},
		"population_max": {"unit": "人", "default": 10000000.0, "min": 100000.0, "max": 50000000.0},
		"intensity_coefficient": {"unit": "开尔文", "default": 1.5, "min": 0.5, "max": 4.0},
	},
	"allee_effect": {
		"growth_rate": {"unit": "1/月", "default": 0.2, "min": 0.01, "max": 1.0},
		"carrying_capacity": {"unit": "只", "default": 100.0, "min": 10.0, "max": 10000.0},
		"allee_threshold": {"unit": "只", "default": 20.0, "min": 1.0, "max": 1000.0},
		"initial_population": {"unit": "只", "default": 15.0, "min": 1.0, "max": 10000.0},
		"months": {"unit": "月", "default": 100.0, "min": 12.0, "max": 600.0},
	},
	"food_chain_3": {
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
	"shannon_index": {
		"species_min": {"unit": "种", "default": 2.0, "min": 2.0, "max": 20.0},
		"species_max": {"unit": "种", "default": 50.0, "min": 3.0, "max": 200.0},
		"abundance_exponent": {"unit": "无量纲", "default": 1.0, "min": 0.0, "max": 3.0},
	},
	"couette_flow": {
		"plate_speed_m_s": {"unit": "m/s", "default": 1.0, "min": 0.1, "max": 10.0},
		"gap_height_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
	},
	"hydraulic_jump": {
		"froude_min": {"unit": "无量纲", "default": 1.2, "min": 1.0, "max": 3.0},
		"froude_max": {"unit": "无量纲", "default": 10.0, "min": 2.0, "max": 20.0},
	},
	"porous_media": {
		"permeability_min_m2": {"unit": "平方米", "default": 1e-12, "min": 1e-15, "max": 1e-10},
		"permeability_max_m2": {"unit": "平方米", "default": 1e-9, "min": 1e-12, "max": 1e-7},
		"cross_area_m2": {"unit": "平方米", "default": 1.0, "min": 0.1, "max": 1000.0},
		"head_difference_m": {"unit": "米", "default": 10.0, "min": 0.1, "max": 100.0},
		"flow_length_m": {"unit": "米", "default": 100.0, "min": 1.0, "max": 10000.0},
		"viscosity": {"unit": "Pa·s", "default": 0.001, "min": 0.00001, "max": 1.0},
	},
	"stall_speed": {
		"wing_loading_min": {"unit": "N/m²", "default": 50.0, "min": 10.0, "max": 300.0},
		"wing_loading_max": {"unit": "N/m²", "default": 500.0, "min": 100.0, "max": 2000.0},
		"air_density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2.0},
		"max_lift_coefficient": {"unit": "无量纲", "default": 1.6, "min": 0.5, "max": 3.0},
	},
	"propeller_thrust": {
		"shaft_power_w": {"unit": "瓦特", "default": 100000.0, "min": 1000.0, "max": 10000000.0},
		"propeller_efficiency": {"unit": "无量纲", "default": 0.8, "min": 0.2, "max": 1.0},
		"airspeed_min_m_s": {"unit": "m/s", "default": 10.0, "min": 1.0, "max": 50.0},
		"airspeed_max_m_s": {"unit": "m/s", "default": 100.0, "min": 50.0, "max": 300.0},
	},
	"parachute_descent": {
		"mass_min_kg": {"unit": "千克", "default": 10.0, "min": 1.0, "max": 100.0},
		"mass_max_kg": {"unit": "千克", "default": 200.0, "min": 50.0, "max": 1000.0},
		"canopy_area_m2": {"unit": "平方米", "default": 50.0, "min": 1.0, "max": 500.0},
		"air_density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2.0},
		"drag_coefficient": {"unit": "无量纲", "default": 1.4, "min": 0.5, "max": 3.0},
	},
	"pitot_static": {
		"pressure_max_pa": {"unit": "帕斯卡", "default": 5000.0, "min": 100.0, "max": 100000.0},
		"air_density": {"unit": "kg/m³", "default": 1.225, "min": 0.1, "max": 2.0},
	},
	"wheatstone_bridge": {
		"input_voltage_V": {"unit": "伏特", "default": 5.0, "min": 0.1, "max": 100.0},
		"r1_ohm": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
		"r2_ohm": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
		"r3_ohm": {"unit": "欧姆", "default": 1000.0, "min": 1.0, "max": 1000000.0},
		"rx_min_ohm": {"unit": "欧姆", "default": 500.0, "min": 1.0, "max": 100000.0},
		"rx_max_ohm": {"unit": "欧姆", "default": 1500.0, "min": 100.0, "max": 10000000.0},
	},
	"opamp_gain": {
		"input_resistance_ohm": {"unit": "欧姆", "default": 1000.0, "min": 100.0, "max": 1000000.0},
		"feedback_r_min_ohm": {"unit": "欧姆", "default": 1000.0, "min": 100.0, "max": 100000.0},
		"feedback_r_max_ohm": {"unit": "欧姆", "default": 100000.0, "min": 1000.0, "max": 10000000.0},
	},
	"transformer": {
		"primary_voltage_V": {"unit": "伏特", "default": 220.0, "min": 1.0, "max": 10000.0},
		"turns_ratio_min": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 1.0},
		"turns_ratio_max": {"unit": "无量纲", "default": 5.0, "min": 0.1, "max": 20.0},
	},
	"species_competition": {
		"species_count": {"unit": "种", "default": 4.0, "min": 2.0, "max": 6.0},
		"growth_rate": {"unit": "1/月", "default": 0.5, "min": 0.05, "max": 2.0},
		"carrying_capacity": {"unit": "只", "default": 100.0, "min": 10.0, "max": 10000.0},
		"competition_coefficient": {"unit": "无量纲", "default": 0.5, "min": 0.0, "max": 2.0},
		"initial_population": {"unit": "只", "default": 10.0, "min": 1.0, "max": 10000.0},
		"months": {"unit": "月", "default": 80.0, "min": 6.0, "max": 300.0},
	},
	"ideal_gas_law": {
		"moles_mol": {"unit": "摩尔", "default": 1.0, "min": 0.01, "max": 100.0},
		"temperature_K": {"unit": "开尔文", "default": 300.0, "min": 100.0, "max": 2000.0},
		"volume_min_L": {"unit": "升", "default": 1.0, "min": 0.1, "max": 10.0},
		"volume_max_L": {"unit": "升", "default": 100.0, "min": 10.0, "max": 10000.0},
	},
	"carnot_efficiency": {
		"hot_temp_K": {"unit": "开尔文", "default": 600.0, "min": 350.0, "max": 2000.0},
		"cold_min_K": {"unit": "开尔文", "default": 273.0, "min": 100.0, "max": 400.0},
		"cold_max_K": {"unit": "开尔文", "default": 550.0, "min": 300.0, "max": 1000.0},
	},
	"otto_cycle": {
		"ratio_min": {"unit": "无量纲", "default": 4.0, "min": 2.0, "max": 10.0},
		"ratio_max": {"unit": "无量纲", "default": 15.0, "min": 8.0, "max": 20.0},
		"gamma_ratio": {"unit": "无量纲", "default": 1.4, "min": 1.2, "max": 1.67},
	},
	"rankine_efficiency": {
		"condenser_temp_K": {"unit": "开尔文", "default": 310.0, "min": 280.0, "max": 400.0},
		"boiler_min_K": {"unit": "开尔文", "default": 400.0, "min": 350.0, "max": 600.0},
		"boiler_max_K": {"unit": "开尔文", "default": 900.0, "min": 600.0, "max": 1200.0},
		"quality_factor": {"unit": "无量纲", "default": 0.85, "min": 0.5, "max": 1.0},
	},
	"heat_conduction": {
		"conductivity": {"unit": "W/(m·K)", "default": 50.0, "min": 0.01, "max": 400.0},
		"area_m2": {"unit": "平方米", "default": 0.01, "min": 0.0001, "max": 10.0},
		"length_m": {"unit": "米", "default": 0.1, "min": 0.001, "max": 10.0},
		"temp_diff_max_K": {"unit": "开尔文", "default": 500.0, "min": 10.0, "max": 2000.0},
	},
	"newton_cooling": {
		"ambient_temp_C": {"unit": "摄氏度", "default": 25.0, "min": -50.0, "max": 100.0},
		"initial_temp_C": {"unit": "摄氏度", "default": 100.0, "min": -50.0, "max": 1000.0},
		"cooling_coefficient": {"unit": "1/分钟", "default": 0.05, "min": 0.001, "max": 1.0},
		"minutes": {"unit": "分钟", "default": 60.0, "min": 1.0, "max": 600.0},
	},
	"stefan_boltzmann": {
		"emissivity": {"unit": "无量纲", "default": 0.9, "min": 0.05, "max": 1.0},
		"area_m2": {"unit": "平方米", "default": 0.01, "min": 0.0001, "max": 100.0},
		"temp_min_K": {"unit": "开尔文", "default": 300.0, "min": 100.0, "max": 1000.0},
		"temp_max_K": {"unit": "开尔文", "default": 1500.0, "min": 500.0, "max": 3000.0},
	},
	"entropy_change": {
		"mass_kg": {"unit": "千克", "default": 1.0, "min": 0.001, "max": 10000.0},
		"specific_heat": {"unit": "J/(kg·K)", "default": 4186.0, "min": 100.0, "max": 20000.0},
		"initial_temp_K": {"unit": "开尔文", "default": 300.0, "min": 100.0, "max": 1000.0},
		"final_temp_max_K": {"unit": "开尔文", "default": 600.0, "min": 200.0, "max": 2000.0},
	},
	"clausius_clapeyron": {
		"temp_min_C": {"unit": "摄氏度", "default": -20.0, "min": -50.0, "max": 20.0},
		"temp_max_C": {"unit": "摄氏度", "default": 60.0, "min": 20.0, "max": 150.0},
	},
	"adiabatic_process": {
		"initial_pressure_Pa": {"unit": "帕斯卡", "default": 100000.0, "min": 1000.0, "max": 10000000.0},
		"initial_volume_L": {"unit": "升", "default": 2.0, "min": 0.1, "max": 100.0},
		"final_volume_min_L": {"unit": "升", "default": 0.5, "min": 0.01, "max": 10.0},
		"final_volume_max_L": {"unit": "升", "default": 10.0, "min": 1.0, "max": 1000.0},
		"gamma_ratio": {"unit": "无量纲", "default": 1.4, "min": 1.1, "max": 1.67},
	},
	"van_der_waals": {
		"moles_mol": {"unit": "摩尔", "default": 1.0, "min": 0.01, "max": 100.0},
		"temperature_K": {"unit": "开尔文", "default": 300.0, "min": 100.0, "max": 1000.0},
		"attraction_a": {"unit": "Pa·m⁶/mol²", "default": 0.364, "min": 0.0, "max": 10.0},
		"volume_b": {"unit": "m³/mol", "default": 4.27e-5, "min": 1e-6, "max": 1e-3},
		"volume_min_m3": {"unit": "立方米", "default": 0.0001, "min": 1e-5, "max": 0.001},
		"volume_max_m3": {"unit": "立方米", "default": 0.01, "min": 0.001, "max": 1.0},
	},
	"thermal_expansion": {
		"expansion_coefficient": {"unit": "1/K", "default": 1.2e-5, "min": 1e-7, "max": 1e-3},
		"initial_length_m": {"unit": "米", "default": 1.0, "min": 0.001, "max": 1000.0},
		"temp_diff_max_K": {"unit": "开尔文", "default": 200.0, "min": 10.0, "max": 2000.0},
	},
	"heat_exchanger_ntu": {
		"ntu_max": {"unit": "无量纲", "default": 5.0, "min": 0.5, "max": 10.0},
	},
	"exergy_efficiency": {
		"heat_flow_W": {"unit": "瓦特", "default": 1000.0, "min": 1.0, "max": 10000000.0},
		"environment_temp_K": {"unit": "开尔文", "default": 300.0, "min": 200.0, "max": 350.0},
		"cold_temp_K": {"unit": "开尔文", "default": 350.0, "min": 300.0, "max": 500.0},
		"hot_min_K": {"unit": "开尔文", "default": 400.0, "min": 350.0, "max": 800.0},
		"hot_max_K": {"unit": "开尔文", "default": 1500.0, "min": 500.0, "max": 2500.0},
	},
	"thermal_resistance": {
		"heat_flow_W": {"unit": "瓦特", "default": 100.0, "min": 1.0, "max": 100000.0},
		"area_m2": {"unit": "平方米", "default": 1.0, "min": 0.01, "max": 1000.0},
		"insulation_conductivity": {"unit": "W/(m·K)", "default": 0.04, "min": 0.005, "max": 5.0},
		"base_resistance": {"unit": "K/W", "default": 0.1, "min": 0.0, "max": 10.0},
		"thickness_max_m": {"unit": "米", "default": 0.3, "min": 0.01, "max": 2.0},
	},
	"binomial_distribution": {
		"trials": {"unit": "次", "default": 20.0, "min": 2.0, "max": 100.0},
		"probability": {"unit": "无量纲", "default": 0.5, "min": 0.01, "max": 0.99},
	},
	"poisson_distribution": {
		"lambda_rate": {"unit": "次/单位时间", "default": 3.0, "min": 0.1, "max": 50.0},
		"k_max": {"unit": "次", "default": 15.0, "min": 5.0, "max": 100.0},
	},
	"normal_distribution": {
		"mean": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 10.0},
		"std_dev": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
		"x_min": {"unit": "无量纲", "default": -4.0, "min": -20.0, "max": 0.0},
		"x_max": {"unit": "无量纲", "default": 4.0, "min": 0.0, "max": 20.0},
	},
	"exponential_distribution": {
		"lambda_rate": {"unit": "1/单位", "default": 1.0, "min": 0.1, "max": 10.0},
		"x_max": {"unit": "无量纲", "default": 5.0, "min": 0.5, "max": 50.0},
	},
	"central_limit_theorem": {
		"n_min": {"unit": "个", "default": 2.0, "min": 2.0, "max": 20.0},
		"n_max": {"unit": "个", "default": 200.0, "min": 20.0, "max": 1000.0},
	},
	"law_of_large_numbers": {
		"population_mean": {"unit": "无量纲", "default": 0.5, "min": 0.0, "max": 1.0},
		"n_max": {"unit": "个", "default": 2000.0, "min": 100.0, "max": 20000.0},
	},
	"confidence_interval": {
		"std_dev": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
		"z_value": {"unit": "无量纲", "default": 1.96, "min": 1.0, "max": 3.0},
		"n_min": {"unit": "个", "default": 5.0, "min": 2.0, "max": 50.0},
		"n_max": {"unit": "个", "default": 500.0, "min": 50.0, "max": 5000.0},
	},
	"hypothesis_test": {
		"std_dev": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
		"sample_size": {"unit": "个", "default": 30.0, "min": 5.0, "max": 1000.0},
		"significance_level": {"unit": "无量纲", "default": 0.05, "min": 0.001, "max": 0.2},
		"effect_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 1.0},
		"effect_max": {"unit": "无量纲", "default": 1.5, "min": 0.5, "max": 5.0},
	},
	"monte_carlo_pi": {
		"n_max": {"unit": "个", "default": 50000.0, "min": 1000.0, "max": 500000.0},
	},
	"linear_regression": {
		"true_slope": {"unit": "无量纲", "default": 2.0, "min": -10.0, "max": 10.0},
		"true_intercept": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
		"noise_std": {"unit": "无量纲", "default": 1.5, "min": 0.0, "max": 10.0},
		"data_points": {"unit": "个", "default": 30.0, "min": 10.0, "max": 200.0},
	},
	"correlation_coefficient": {
		"noise_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 1.0},
		"noise_max": {"unit": "无量纲", "default": 3.0, "min": 0.5, "max": 10.0},
		"data_points": {"unit": "个", "default": 200.0, "min": 50.0, "max": 2000.0},
	},
	"chi_square_pdf": {
		"degrees_of_freedom": {"unit": "自由度", "default": 5.0, "min": 1.0, "max": 50.0},
		"x_max": {"unit": "无量纲", "default": 25.0, "min": 5.0, "max": 100.0},
	},
	"t_distribution": {
		"degrees_of_freedom": {"unit": "自由度", "default": 10.0, "min": 1.0, "max": 100.0},
		"x_min": {"unit": "无量纲", "default": -5.0, "min": -10.0, "max": 0.0},
		"x_max": {"unit": "无量纲", "default": 5.0, "min": 0.0, "max": 10.0},
	},
	"bayes_theorem": {
		"sensitivity": {"unit": "无量纲", "default": 0.9, "min": 0.5, "max": 1.0},
		"specificity": {"unit": "无量纲", "default": 0.95, "min": 0.5, "max": 1.0},
	},
	"random_walk": {
		"steps": {"unit": "步", "default": 500.0, "min": 50.0, "max": 5000.0},
		"walkers": {"unit": "条", "default": 300.0, "min": 10.0, "max": 1000.0},
	},
	"erdos_renyi_giant": {
		"nodes": {"unit": "个", "default": 1000.0, "min": 100.0, "max": 100000.0},
		"avg_degree_min": {"unit": "无量纲", "default": 0.2, "min": 0.0, "max": 1.0},
		"avg_degree_max": {"unit": "无量纲", "default": 3.0, "min": 1.0, "max": 10.0},
	},
	"watts_strogatz": {
		"nodes": {"unit": "个", "default": 500.0, "min": 100.0, "max": 10000.0},
		"neighbors": {"unit": "个", "default": 4.0, "min": 2.0, "max": 20.0},
		"p_min": {"unit": "无量纲", "default": 0.0001, "min": 1e-5, "max": 0.01},
		"p_max": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 1.0},
	},
	"barabasi_scale_free": {
		"nodes": {"unit": "个", "default": 3000.0, "min": 500.0, "max": 20000.0},
		"new_edges": {"unit": "条", "default": 2.0, "min": 1.0, "max": 5.0},
		"k_max": {"unit": "度", "default": 30.0, "min": 10.0, "max": 100.0},
	},
	"hub_growth": {
		"nodes_max": {"unit": "个", "default": 2000.0, "min": 200.0, "max": 10000.0},
		"new_edges": {"unit": "条", "default": 2.0, "min": 1.0, "max": 5.0},
	},
	"erdos_renyi_connectivity": {
		"nodes": {"unit": "个", "default": 60.0, "min": 20.0, "max": 200.0},
		"repeats": {"unit": "次", "default": 50.0, "min": 10.0, "max": 200.0},
		"p_min": {"unit": "无量纲", "default": 0.01, "min": 0.001, "max": 0.1},
		"p_max": {"unit": "无量纲", "default": 0.2, "min": 0.05, "max": 0.5},
	},
	"sir_on_network": {
		"nodes": {"unit": "个", "default": 500.0, "min": 100.0, "max": 5000.0},
		"avg_degree": {"unit": "无量纲", "default": 6.0, "min": 2.0, "max": 20.0},
		"beta_min": {"unit": "1/步", "default": 0.05, "min": 0.01, "max": 0.3},
		"beta_max": {"unit": "1/步", "default": 0.5, "min": 0.1, "max": 1.0},
		"recovery_rate": {"unit": "1/步", "default": 0.2, "min": 0.05, "max": 0.5},
	},
	"network_diameter": {
		"nodes_max": {"unit": "个", "default": 128.0, "min": 16.0, "max": 1024.0},
	},
	"clustering_coefficient": {
		"neighbors": {"unit": "个", "default": 4.0, "min": 3.0, "max": 20.0},
		"p_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.1},
		"p_max": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 1.0},
	},
	"small_world_path": {
		"nodes": {"unit": "个", "default": 200.0, "min": 50.0, "max": 2000.0},
		"neighbors": {"unit": "个", "default": 4.0, "min": 2.0, "max": 10.0},
		"p_min": {"unit": "无量纲", "default": 0.0001, "min": 1e-5, "max": 0.01},
		"p_max": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 1.0},
	},
	"percolation_transition": {
		"nodes": {"unit": "个", "default": 1000.0, "min": 200.0, "max": 5000.0},
		"avg_degree": {"unit": "无量纲", "default": 4.0, "min": 2.0, "max": 20.0},
	},
	"centrality_measures": {
		"nodes": {"unit": "个", "default": 200.0, "min": 50.0, "max": 1000.0},
		"avg_degree": {"unit": "无量纲", "default": 6.0, "min": 2.0, "max": 20.0},
	},
	"community_modularity": {
		"nodes": {"unit": "个", "default": 400.0, "min": 100.0, "max": 2000.0},
		"p_in": {"unit": "无量纲", "default": 0.05, "min": 0.01, "max": 0.2},
		"p_out_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.01},
		"p_out_max": {"unit": "无量纲", "default": 0.05, "min": 0.01, "max": 0.2},
	},
	"network_robustness": {
		"nodes": {"unit": "个", "default": 1000.0, "min": 200.0, "max": 5000.0},
		"avg_degree": {"unit": "无量纲", "default": 4.0, "min": 2.0, "max": 20.0},
	},
	"six_degrees": {
		"avg_degree": {"unit": "无量纲", "default": 6.0, "min": 2.0, "max": 50.0},
		"n_min": {"unit": "个", "default": 100.0, "min": 10.0, "max": 1000.0},
		"n_max": {"unit": "个", "default": 100000.0, "min": 10000.0, "max": 10000000.0},
	},
	"erdos_renyi_degree": {
		"avg_degree": {"unit": "无量纲", "default": 6.0, "min": 0.5, "max": 30.0},
		"k_max": {"unit": "度", "default": 20.0, "min": 5.0, "max": 100.0},
	},
	"linear_programming": {
		"profit_x": {"unit": "元/件", "default": 30.0, "min": 1.0, "max": 100.0},
		"profit_y": {"unit": "元/件", "default": 50.0, "min": 1.0, "max": 100.0},
		"limit_x": {"unit": "件", "default": 40.0, "min": 5.0, "max": 200.0},
		"limit_y": {"unit": "件", "default": 30.0, "min": 5.0, "max": 200.0},
		"shared_min": {"unit": "件", "default": 10.0, "min": 0.0, "max": 50.0},
		"shared_max": {"unit": "件", "default": 100.0, "min": 50.0, "max": 300.0},
	},
	"transportation_problem": {
		"supply_min": {"unit": "吨", "default": 10.0, "min": 1.0, "max": 100.0},
		"supply_max": {"unit": "吨", "default": 200.0, "min": 50.0, "max": 1000.0},
		"cost_low": {"unit": "元/吨", "default": 2.0, "min": 0.5, "max": 20.0},
		"cost_high": {"unit": "元/吨", "default": 8.0, "min": 1.0, "max": 50.0},
	},
	"assignment_problem": {
		"n_min": {"unit": "个", "default": 2.0, "min": 2.0, "max": 6.0},
		"n_max": {"unit": "个", "default": 8.0, "min": 3.0, "max": 8.0},
	},
	"queueing_mm1": {
		"service_rate": {"unit": "人/时", "default": 10.0, "min": 1.0, "max": 100.0},
		"rho_min": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 0.5},
		"rho_max": {"unit": "无量纲", "default": 0.95, "min": 0.5, "max": 0.99},
	},
	"queueing_mmc": {
		"servers": {"unit": "台", "default": 3.0, "min": 1.0, "max": 20.0},
		"service_rate": {"unit": "人/时", "default": 10.0, "min": 1.0, "max": 100.0},
		"rho_min": {"unit": "无量纲", "default": 0.2, "min": 0.05, "max": 0.5},
		"rho_max": {"unit": "无量纲", "default": 0.98, "min": 0.5, "max": 0.99},
	},
	"inventory_eoq": {
		"demand_min": {"unit": "件/年", "default": 100.0, "min": 10.0, "max": 1000.0},
		"demand_max": {"unit": "件/年", "default": 10000.0, "min": 1000.0, "max": 100000.0},
		"setup_cost": {"unit": "元/次", "default": 50.0, "min": 1.0, "max": 1000.0},
		"holding_cost": {"unit": "元/件·年", "default": 2.0, "min": 0.1, "max": 50.0},
	},
	"newsvendor": {
		"price": {"unit": "元", "default": 10.0, "min": 1.0, "max": 100.0},
		"cost": {"unit": "元", "default": 4.0, "min": 0.5, "max": 50.0},
		"salvage": {"unit": "元", "default": 2.0, "min": 0.0, "max": 20.0},
		"mean_demand": {"unit": "件", "default": 100.0, "min": 10.0, "max": 1000.0},
		"std_demand": {"unit": "件", "default": 30.0, "min": 1.0, "max": 300.0},
		"q_min": {"unit": "件", "default": 20.0, "min": 0.0, "max": 100.0},
		"q_max": {"unit": "件", "default": 220.0, "min": 100.0, "max": 1000.0},
	},
	"shortest_path": {
		"grid_min": {"unit": "格", "default": 5.0, "min": 2.0, "max": 20.0},
		"grid_max": {"unit": "格", "default": 30.0, "min": 10.0, "max": 60.0},
	},
	"knapsack": {
		"capacity_min": {"unit": "单位", "default": 5.0, "min": 1.0, "max": 30.0},
		"capacity_max": {"unit": "单位", "default": 60.0, "min": 20.0, "max": 200.0},
	},
	"traveling_salesman": {
		"cities_min": {"unit": "座", "default": 5.0, "min": 3.0, "max": 20.0},
		"cities_max": {"unit": "座", "default": 60.0, "min": 20.0, "max": 100.0},
	},
	"critical_path": {
		"sigma_min": {"unit": "天", "default": 0.1, "min": 0.01, "max": 1.0},
		"sigma_max": {"unit": "天", "default": 5.0, "min": 1.0, "max": 10.0},
	},
	"decision_tree": {
		"investment_cost": {"unit": "元", "default": 100.0, "min": 1.0, "max": 10000.0},
		"success_gain": {"unit": "元", "default": 300.0, "min": 10.0, "max": 100000.0},
		"p_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.5},
		"p_max": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 1.0},
	},
	"markov_chain": {
		"retention": {"unit": "无量纲", "default": 0.9, "min": 0.1, "max": 0.99},
		"acquisition": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 0.5},
		"steps": {"unit": "月", "default": 60.0, "min": 10.0, "max": 300.0},
	},
	"forecasting_moving_avg": {
		"window_min": {"unit": "期", "default": 1.0, "min": 1.0, "max": 10.0},
		"window_max": {"unit": "期", "default": 20.0, "min": 5.0, "max": 50.0},
	},
	"game_saddle": {
		"payoff_a": {"unit": "无量纲", "default": 3.0, "min": -10.0, "max": 10.0},
		"payoff_b": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
		"param_min": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 0.0},
		"param_max": {"unit": "无量纲", "default": 10.0, "min": 0.0, "max": 20.0},
	},
	"reaction_rate_first": {
		"rate_constant": {"unit": "1/分钟", "default": 0.1, "min": 0.001, "max": 2.0},
		"initial_concentration": {"unit": "mol/L", "default": 1.0, "min": 0.01, "max": 10.0},
		"minutes": {"unit": "分钟", "default": 30.0, "min": 1.0, "max": 600.0},
	},
	"reaction_rate_second": {
		"rate_constant": {"unit": "L/(mol·min)", "default": 0.05, "min": 0.001, "max": 2.0},
		"initial_concentration": {"unit": "mol/L", "default": 1.0, "min": 0.01, "max": 10.0},
		"minutes": {"unit": "分钟", "default": 60.0, "min": 1.0, "max": 600.0},
	},
	"arrhenius": {
		"pre_exponential": {"unit": "1/s", "default": 1e12, "min": 1e6, "max": 1e15},
		"activation_energy": {"unit": "kJ/mol", "default": 80.0, "min": 10.0, "max": 300.0},
		"temp_min_K": {"unit": "开尔文", "default": 280.0, "min": 200.0, "max": 350.0},
		"temp_max_K": {"unit": "开尔文", "default": 400.0, "min": 350.0, "max": 800.0},
	},
	"equilibrium_constant": {
		"k_reference": {"unit": "无量纲", "default": 1.0, "min": 0.001, "max": 1000.0},
		"enthalpy_kj": {"unit": "kJ/mol", "default": -50.0, "min": -300.0, "max": 300.0},
		"reference_temp_K": {"unit": "开尔文", "default": 298.0, "min": 250.0, "max": 400.0},
		"temp_min_K": {"unit": "开尔文", "default": 280.0, "min": 250.0, "max": 350.0},
		"temp_max_K": {"unit": "开尔文", "default": 500.0, "min": 350.0, "max": 800.0},
	},
	"ph_calculation": {
		"concentration_min": {"unit": "mol/L", "default": 1e-8, "min": 1e-12, "max": 1e-6},
		"concentration_max": {"unit": "mol/L", "default": 0.1, "min": 0.001, "max": 1.0},
	},
	"acid_base_titration": {
		"acid_concentration": {"unit": "mol/L", "default": 0.1, "min": 0.001, "max": 1.0},
		"acid_volume_ml": {"unit": "毫升", "default": 25.0, "min": 1.0, "max": 100.0},
		"base_concentration": {"unit": "mol/L", "default": 0.1, "min": 0.001, "max": 1.0},
		"ka": {"unit": "无量纲", "default": 1.8e-5, "min": 1e-10, "max": 0.1},
		"titrant_max_ml": {"unit": "毫升", "default": 50.0, "min": 5.0, "max": 200.0},
	},
	"buffer_capacity": {
		"ka": {"unit": "无量纲", "default": 1.8e-5, "min": 1e-10, "max": 0.1},
		"total_concentration": {"unit": "mol/L", "default": 0.1, "min": 0.001, "max": 1.0},
	},
	"solubility_product": {
		"ksp_min": {"unit": "无量纲", "default": 1e-12, "min": 1e-20, "max": 1e-10},
		"ksp_max": {"unit": "无量纲", "default": 1e-4, "min": 1e-8, "max": 1e-2},
	},
	"partial_pressure": {
		"total_pressure_kPa": {"unit": "kPa", "default": 101.3, "min": 10.0, "max": 1000.0},
	},
	"lechatelier_equilibrium": {
		"equilibrium_constant": {"unit": "无量纲", "default": 10.0, "min": 0.01, "max": 1000.0},
		"b_concentration": {"unit": "mol/L", "default": 1.0, "min": 0.01, "max": 10.0},
		"a_min": {"unit": "mol/L", "default": 0.1, "min": 0.01, "max": 1.0},
		"a_max": {"unit": "mol/L", "default": 10.0, "min": 1.0, "max": 100.0},
	},
	"electrolysis_faraday": {
		"molar_mass": {"unit": "g/mol", "default": 63.5, "min": 1.0, "max": 300.0},
		"current_A": {"unit": "安培", "default": 2.0, "min": 0.1, "max": 100.0},
		"electrons": {"unit": "个", "default": 2.0, "min": 1.0, "max": 6.0},
		"hours": {"unit": "小时", "default": 10.0, "min": 0.5, "max": 100.0},
	},
	"nernst_equation": {
		"standard_potential_V": {"unit": "伏特", "default": 1.1, "min": -3.0, "max": 3.0},
		"electrons": {"unit": "个", "default": 2.0, "min": 1.0, "max": 6.0},
		"temperature_C": {"unit": "摄氏度", "default": 25.0, "min": 0.0, "max": 100.0},
		"q_min": {"unit": "无量纲", "default": 0.01, "min": 0.0001, "max": 0.1},
		"q_max": {"unit": "无量纲", "default": 100.0, "min": 1.0, "max": 10000.0},
	},
	"michaelis_menten": {
		"vmax": {"unit": "无量纲", "default": 100.0, "min": 1.0, "max": 10000.0},
		"km": {"unit": "mol/L", "default": 0.5, "min": 0.001, "max": 10.0},
		"substrate_min": {"unit": "mol/L", "default": 0.01, "min": 0.0001, "max": 0.1},
		"substrate_max": {"unit": "mol/L", "default": 10.0, "min": 0.1, "max": 100.0},
	},
	"radioactive_decay": {
		"half_life_years": {"unit": "年", "default": 5730.0, "min": 1.0, "max": 1000000.0},
		"initial_amount": {"unit": "无量纲", "default": 100.0, "min": 1.0, "max": 1000000.0},
		"years": {"unit": "年", "default": 30000.0, "min": 100.0, "max": 10000000.0},
	},
	"combustion_enthalpy": {
		"chain_max": {"unit": "个", "default": 10.0, "min": 2.0, "max": 30.0},
	},
	"coulomb_law": {
		"charge1_C": {"unit": "库仑", "default": 1e-6, "min": 1e-9, "max": 0.01},
		"charge2_C": {"unit": "库仑", "default": 1e-6, "min": 1e-9, "max": 0.01},
		"distance_min_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
		"distance_max_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
	},
	"electric_field_point": {
		"charge_C": {"unit": "库仑", "default": 1e-6, "min": 1e-9, "max": 0.01},
		"distance_min_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
		"distance_max_m": {"unit": "米", "default": 2.0, "min": 0.1, "max": 10.0},
	},
	"electric_potential": {
		"charge_C": {"unit": "库仑", "default": 1e-6, "min": 1e-9, "max": 0.01},
		"distance_min_m": {"unit": "米", "default": 0.05, "min": 0.01, "max": 0.5},
		"distance_max_m": {"unit": "米", "default": 5.0, "min": 0.5, "max": 20.0},
	},
	"parallel_plate_capacitor": {
		"area_m2": {"unit": "平方米", "default": 0.01, "min": 0.0001, "max": 1.0},
		"relative_permittivity": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 100.0},
		"gap_min_m": {"unit": "米", "default": 0.0001, "min": 1e-5, "max": 0.001},
		"gap_max_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
	},
	"capacitor_energy": {
		"capacitance_F": {"unit": "法拉", "default": 1e-6, "min": 1e-9, "max": 0.01},
		"voltage_max_V": {"unit": "伏特", "default": 100.0, "min": 1.0, "max": 10000.0},
	},
	"resistivity_ohm": {
		"resistivity": {"unit": "Ω·m", "default": 1.68e-8, "min": 1e-9, "max": 1e-5},
		"cross_area_m2": {"unit": "平方米", "default": 1e-6, "min": 1e-8, "max": 1e-3},
		"length_max_m": {"unit": "米", "default": 100.0, "min": 1.0, "max": 10000.0},
	},
	"lorentz_force": {
		"charge_C": {"unit": "库仑", "default": 1.6e-19, "min": 1e-20, "max": 1e-6},
		"velocity_m_s": {"unit": "m/s", "default": 1e6, "min": 1000.0, "max": 1e8},
		"magnetic_field_T": {"unit": "特斯拉", "default": 0.5, "min": 0.01, "max": 10.0},
	},
	"biot_savart": {
		"current_A": {"unit": "安培", "default": 10.0, "min": 0.1, "max": 1000.0},
		"distance_min_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
		"distance_max_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
	},
	"solenoid_field": {
		"turns_per_meter": {"unit": "匝/米", "default": 1000.0, "min": 100.0, "max": 100000.0},
		"current_max_A": {"unit": "安培", "default": 10.0, "min": 0.1, "max": 100.0},
	},
	"faraday_induction": {
		"turns": {"unit": "匝", "default": 100.0, "min": 1.0, "max": 10000.0},
		"magnetic_field_T": {"unit": "特斯拉", "default": 0.5, "min": 0.01, "max": 5.0},
		"loop_area_m2": {"unit": "平方米", "default": 0.01, "min": 0.0001, "max": 1.0},
		"angular_velocity": {"unit": "rad/s", "default": 50.0, "min": 1.0, "max": 1000.0},
		"seconds": {"unit": "秒", "default": 0.5, "min": 0.05, "max": 5.0},
	},
	"skin_effect": {
		"conductivity": {"unit": "S/m", "default": 5.8e7, "min": 1e5, "max": 1e8},
		"freq_min_hz": {"unit": "赫兹", "default": 1000.0, "min": 10.0, "max": 10000.0},
		"freq_max_hz": {"unit": "赫兹", "default": 1e8, "min": 1e6, "max": 1e10},
	},
	"wave_impedance": {
		"epsilon_min": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 10.0},
		"epsilon_max": {"unit": "无量纲", "default": 80.0, "min": 10.0, "max": 200.0},
	},
	"transmission_wavelength": {
		"freq_min_mhz": {"unit": "MHz", "default": 1.0, "min": 0.1, "max": 100.0},
		"freq_max_mhz": {"unit": "MHz", "default": 10000.0, "min": 100.0, "max": 100000.0},
	},
	"magnetic_dipole": {
		"magnetic_moment": {"unit": "A·m²", "default": 1.0, "min": 0.001, "max": 1000.0},
		"distance_min_m": {"unit": "米", "default": 0.1, "min": 0.01, "max": 1.0},
		"distance_max_m": {"unit": "米", "default": 2.0, "min": 0.5, "max": 20.0},
	},
	"hall_effect": {
		"current_A": {"unit": "安培", "default": 1.0, "min": 0.01, "max": 100.0},
		"carrier_density": {"unit": "个/m³", "default": 8.5e28, "min": 1e20, "max": 1e30},
		"thickness_m": {"unit": "米", "default": 1e-3, "min": 1e-5, "max": 0.01},
		"b_max_T": {"unit": "特斯拉", "default": 2.0, "min": 0.1, "max": 20.0},
	},
	"snell_law": {
		"n1": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 3.0},
		"n2": {"unit": "无量纲", "default": 1.5, "min": 1.0, "max": 3.0},
	},
	"critical_angle": {
		"n1": {"unit": "无量纲", "default": 1.5, "min": 1.2, "max": 3.0},
		"ratio_min": {"unit": "无量纲", "default": 0.2, "min": 0.05, "max": 0.5},
		"ratio_max": {"unit": "无量纲", "default": 0.95, "min": 0.5, "max": 0.99},
	},
	"lens_equation": {
		"focal_length_cm": {"unit": "厘米", "default": 10.0, "min": 1.0, "max": 100.0},
		"object_dist_min_cm": {"unit": "厘米", "default": 2.0, "min": 0.5, "max": 10.0},
		"object_dist_max_cm": {"unit": "厘米", "default": 100.0, "min": 10.0, "max": 500.0},
	},
	"magnification": {
		"focal_length_cm": {"unit": "厘米", "default": 10.0, "min": 1.0, "max": 100.0},
		"object_dist_min_cm": {"unit": "厘米", "default": 5.0, "min": 1.0, "max": 20.0},
		"object_dist_max_cm": {"unit": "厘米", "default": 100.0, "min": 20.0, "max": 500.0},
	},
	"thin_film_interference": {
		"film_index": {"unit": "无量纲", "default": 1.38, "min": 1.2, "max": 2.5},
		"wavelength_nm": {"unit": "纳米", "default": 550.0, "min": 380.0, "max": 780.0},
		"thickness_max_nm": {"unit": "纳米", "default": 800.0, "min": 100.0, "max": 5000.0},
	},
	"single_slit_diffraction": {
		"slit_width_um": {"unit": "微米", "default": 5.0, "min": 0.5, "max": 100.0},
		"wavelength_nm": {"unit": "纳米", "default": 550.0, "min": 380.0, "max": 780.0},
		"angle_max_deg": {"unit": "度", "default": 20.0, "min": 2.0, "max": 60.0},
	},
	"diffraction_grating": {
		"n_slits": {"unit": "条", "default": 10.0, "min": 2.0, "max": 100.0},
		"spacing_um": {"unit": "微米", "default": 2.0, "min": 0.5, "max": 20.0},
		"wavelength_nm": {"unit": "纳米", "default": 550.0, "min": 380.0, "max": 780.0},
		"angle_max_deg": {"unit": "度", "default": 30.0, "min": 5.0, "max": 60.0},
	},
	"young_double_slit": {
		"slit_separation_mm": {"unit": "毫米", "default": 0.5, "min": 0.1, "max": 5.0},
		"wavelength_nm": {"unit": "纳米", "default": 550.0, "min": 380.0, "max": 780.0},
		"screen_distance_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
		"position_max_cm": {"unit": "厘米", "default": 3.0, "min": 0.5, "max": 20.0},
	},
	"brewster_angle": {
		"n1": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 2.0},
		"n2_min": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 1.5},
		"n2_max": {"unit": "无量纲", "default": 3.0, "min": 1.5, "max": 4.0},
	},
	"fresnel_reflectance": {
		"n1": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 2.0},
		"n2": {"unit": "无量纲", "default": 1.5, "min": 1.0, "max": 3.0},
	},
	"optical_fiber_na": {
		"core_index": {"unit": "无量纲", "default": 1.5, "min": 1.3, "max": 2.0},
		"cladding_min": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 1.3},
		"cladding_max": {"unit": "无量纲", "default": 1.49, "min": 1.3, "max": 1.5},
	},
	"doppler_shift_light": {
		"wavelength_nm": {"unit": "纳米", "default": 550.0, "min": 100.0, "max": 2000.0},
		"velocity_max_km_s": {"unit": "km/s", "default": 100000.0, "min": 1000.0, "max": 250000.0},
	},
	"planck_curve": {
		"temperature_K": {"unit": "开尔文", "default": 5800.0, "min": 500.0, "max": 10000.0},
		"wavelength_min_nm": {"unit": "纳米", "default": 100.0, "min": 10.0, "max": 500.0},
		"wavelength_max_nm": {"unit": "纳米", "default": 3000.0, "min": 500.0, "max": 10000.0},
	},
	"rayleigh_scattering": {
		"wavelength_min_nm": {"unit": "纳米", "default": 380.0, "min": 100.0, "max": 500.0},
		"wavelength_max_nm": {"unit": "纳米", "default": 750.0, "min": 500.0, "max": 1000.0},
	},
	"fabry_perot": {
		"finesse_coefficient": {"unit": "无量纲", "default": 30.0, "min": 1.0, "max": 500.0},
	},
	"sound_speed": {
		"gamma_ratio": {"unit": "无量纲", "default": 1.4, "min": 1.2, "max": 1.67},
		"molar_mass": {"unit": "kg/mol", "default": 0.029, "min": 0.002, "max": 0.2},
		"temp_min_C": {"unit": "摄氏度", "default": -30.0, "min": -100.0, "max": 0.0},
		"temp_max_C": {"unit": "摄氏度", "default": 100.0, "min": 0.0, "max": 500.0},
	},
	"doppler_effect": {
		"source_freq_hz": {"unit": "赫兹", "default": 1000.0, "min": 20.0, "max": 20000.0},
		"velocity_min_m_s": {"unit": "m/s", "default": -50.0, "min": -300.0, "max": 0.0},
		"velocity_max_m_s": {"unit": "m/s", "default": 50.0, "min": 0.0, "max": 300.0},
	},
	"sound_pressure_level": {
		"sound_power_level_db": {"unit": "dB", "default": 100.0, "min": 50.0, "max": 140.0},
		"distance_min_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
		"distance_max_m": {"unit": "米", "default": 100.0, "min": 10.0, "max": 1000.0},
	},
	"standing_wave_tube": {
		"length_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
		"speed_m_s": {"unit": "m/s", "default": 343.0, "min": 100.0, "max": 5000.0},
		"harmonic_max": {"unit": "阶", "default": 10.0, "min": 2.0, "max": 30.0},
	},
	"organ_pipe": {
		"length_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
		"speed_m_s": {"unit": "m/s", "default": 343.0, "min": 100.0, "max": 5000.0},
		"harmonic_max": {"unit": "阶", "default": 10.0, "min": 2.0, "max": 30.0},
	},
	"string_frequency": {
		"tension_N": {"unit": "牛顿", "default": 100.0, "min": 1.0, "max": 10000.0},
		"linear_density": {"unit": "kg/m", "default": 0.001, "min": 0.0001, "max": 0.1},
		"length_min_m": {"unit": "米", "default": 0.1, "min": 0.01, "max": 0.5},
		"length_max_m": {"unit": "米", "default": 1.0, "min": 0.5, "max": 5.0},
	},
	"wave_intensity": {
		"power_W": {"unit": "瓦特", "default": 1.0, "min": 0.001, "max": 10000.0},
		"distance_min_m": {"unit": "米", "default": 0.5, "min": 0.1, "max": 2.0},
		"distance_max_m": {"unit": "米", "default": 20.0, "min": 5.0, "max": 100.0},
	},
	"acoustic_impedance": {
		"density_min": {"unit": "kg/m³", "default": 1.0, "min": 0.1, "max": 100.0},
		"density_max": {"unit": "kg/m³", "default": 1500.0, "min": 100.0, "max": 20000.0},
		"speed_m_s": {"unit": "m/s", "default": 1500.0, "min": 300.0, "max": 6000.0},
	},
	"reverberation_time": {
		"room_volume_m3": {"unit": "立方米", "default": 200.0, "min": 10.0, "max": 100000.0},
		"absorption_coefficient": {"unit": "无量纲", "default": 0.2, "min": 0.01, "max": 1.0},
		"area_min_m2": {"unit": "平方米", "default": 50.0, "min": 5.0, "max": 500.0},
		"area_max_m2": {"unit": "平方米", "default": 1000.0, "min": 100.0, "max": 50000.0},
	},
	"helmholtz_resonator": {
		"speed_m_s": {"unit": "m/s", "default": 343.0, "min": 100.0, "max": 5000.0},
		"cavity_volume_m3": {"unit": "立方米", "default": 0.001, "min": 1e-5, "max": 0.1},
		"neck_length_m": {"unit": "米", "default": 0.05, "min": 0.001, "max": 0.5},
		"neck_area_min_m2": {"unit": "平方米", "default": 1e-5, "min": 1e-6, "max": 0.0001},
		"neck_area_max_m2": {"unit": "平方米", "default": 1e-3, "min": 0.0001, "max": 0.01},
	},
	"beat_frequency": {
		"freq1_hz": {"unit": "赫兹", "default": 100.0, "min": 10.0, "max": 1000.0},
		"freq2_hz": {"unit": "赫兹", "default": 105.0, "min": 11.0, "max": 1100.0},
		"seconds": {"unit": "秒", "default": 0.5, "min": 0.05, "max": 5.0},
	},
	"decibel_addition": {
		"single_source_db": {"unit": "dB", "default": 80.0, "min": 20.0, "max": 130.0},
		"source_max": {"unit": "个", "default": 20.0, "min": 2.0, "max": 100.0},
	},
	"threshold_of_hearing": {
		"freq_min_hz": {"unit": "赫兹", "default": 20.0, "min": 20.0, "max": 100.0},
		"freq_max_hz": {"unit": "赫兹", "default": 20000.0, "min": 5000.0, "max": 20000.0},
	},
	"air_attenuation": {
		"humidity_percent": {"unit": "%", "default": 50.0, "min": 0.0, "max": 100.0},
		"freq_min_hz": {"unit": "赫兹", "default": 100.0, "min": 20.0, "max": 1000.0},
		"freq_max_hz": {"unit": "赫兹", "default": 10000.0, "min": 1000.0, "max": 20000.0},
	},
	"sonar_echo": {
		"speed_m_s": {"unit": "m/s", "default": 1500.0, "min": 1000.0, "max": 6000.0},
		"time_max_s": {"unit": "秒", "default": 2.0, "min": 0.1, "max": 60.0},
	},
	"hooke_law": {
		"youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
		"strain_max": {"unit": "无量纲", "default": 0.005, "min": 0.0001, "max": 0.05},
	},
	"axial_deformation": {
		"length_m": {"unit": "米", "default": 2.0, "min": 0.1, "max": 100.0},
		"area_m2": {"unit": "平方米", "default": 1e-4, "min": 1e-6, "max": 0.01},
		"youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
		"load_max_kN": {"unit": "kN", "default": 100.0, "min": 1.0, "max": 10000.0},
	},
	"beam_bending": {
		"length_m": {"unit": "米", "default": 4.0, "min": 0.5, "max": 50.0},
		"inertia_m4": {"unit": "m⁴", "default": 1e-5, "min": 1e-8, "max": 0.001},
		"youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
		"load_max_kN": {"unit": "kN", "default": 50.0, "min": 1.0, "max": 10000.0},
	},
	"cantilever_deflection": {
		"distributed_load_N_m": {"unit": "N/m", "default": 1000.0, "min": 10.0, "max": 100000.0},
		"inertia_m4": {"unit": "m⁴", "default": 1e-5, "min": 1e-8, "max": 0.001},
		"youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
		"length_max_m": {"unit": "米", "default": 5.0, "min": 1.0, "max": 30.0},
	},
	"buckling_euler": {
		"inertia_m4": {"unit": "m⁴", "default": 1e-6, "min": 1e-9, "max": 0.001},
		"youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
		"k_factor": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 2.0},
		"length_max_m": {"unit": "米", "default": 5.0, "min": 1.0, "max": 30.0},
	},
	"shear_stress": {
		"area_m2": {"unit": "平方米", "default": 1e-3, "min": 1e-5, "max": 0.1},
		"shear_max_kN": {"unit": "kN", "default": 100.0, "min": 1.0, "max": 10000.0},
	},
	"torsion_shaft": {
		"length_m": {"unit": "米", "default": 1.0, "min": 0.1, "max": 10.0},
		"polar_inertia_m4": {"unit": "m⁴", "default": 1e-6, "min": 1e-9, "max": 0.001},
		"shear_modulus_GPa": {"unit": "GPa", "default": 80.0, "min": 10.0, "max": 300.0},
		"torque_max_kNm": {"unit": "kN·m", "default": 20.0, "min": 0.1, "max": 1000.0},
	},
	"bending_stress": {
		"distance_to_neutral_m": {"unit": "米", "default": 0.05, "min": 0.001, "max": 1.0},
		"inertia_m4": {"unit": "m⁴", "default": 1e-5, "min": 1e-8, "max": 0.001},
		"moment_max_kNm": {"unit": "kN·m", "default": 100.0, "min": 1.0, "max": 10000.0},
	},
	"mohr_circle": {
		"sigma_x_MPa": {"unit": "MPa", "default": 80.0, "min": -500.0, "max": 500.0},
		"sigma_y_MPa": {"unit": "MPa", "default": 20.0, "min": -500.0, "max": 500.0},
		"tau_xy_MPa": {"unit": "MPa", "default": 30.0, "min": -500.0, "max": 500.0},
	},
	"pressure_vessel": {
		"radius_m": {"unit": "米", "default": 0.5, "min": 0.05, "max": 5.0},
		"thickness_m": {"unit": "米", "default": 0.01, "min": 0.001, "max": 0.1},
		"pressure_max_MPa": {"unit": "MPa", "default": 5.0, "min": 0.1, "max": 100.0},
	},
	"spring_energy": {
		"spring_constant": {"unit": "N/m", "default": 1000.0, "min": 1.0, "max": 1000000.0},
		"displacement_max_m": {"unit": "米", "default": 0.1, "min": 0.001, "max": 1.0},
	},
	"natural_frequency": {
		"spring_constant": {"unit": "N/m", "default": 10000.0, "min": 10.0, "max": 10000000.0},
		"mass_min_kg": {"unit": "千克", "default": 1.0, "min": 0.01, "max": 10.0},
		"mass_max_kg": {"unit": "千克", "default": 100.0, "min": 10.0, "max": 10000.0},
	},
	"thermal_stress": {
		"youngs_modulus_GPa": {"unit": "GPa", "default": 200.0, "min": 1.0, "max": 500.0},
		"expansion_coefficient": {"unit": "1/K", "default": 1.2e-5, "min": 1e-7, "max": 1e-3},
		"temp_diff_max_K": {"unit": "开尔文", "default": 100.0, "min": 5.0, "max": 1000.0},
	},
	"fatigue_sn_curve": {
		"c_constant": {"unit": "无量纲", "default": 1e12, "min": 1e8, "max": 1e16},
		"m_exponent": {"unit": "无量纲", "default": 3.0, "min": 1.0, "max": 10.0},
		"stress_min_MPa": {"unit": "MPa", "default": 50.0, "min": 10.0, "max": 200.0},
		"stress_max_MPa": {"unit": "MPa", "default": 400.0, "min": 100.0, "max": 1000.0},
	},
	"von_mises_yield": {
		"sigma1_MPa": {"unit": "MPa", "default": 200.0, "min": -500.0, "max": 500.0},
		"sigma2_min_MPa": {"unit": "MPa", "default": -200.0, "min": -500.0, "max": 0.0},
		"sigma2_max_MPa": {"unit": "MPa", "default": 200.0, "min": 0.0, "max": 500.0},
		"yield_strength_MPa": {"unit": "MPa", "default": 250.0, "min": 50.0, "max": 2000.0},
	},
	"mixture_density": {
		"density1": {"unit": "kg/m³", "default": 8000.0, "min": 100.0, "max": 20000.0},
		"density2": {"unit": "kg/m³", "default": 2700.0, "min": 100.0, "max": 20000.0},
	},
	"composite_modulus": {
		"matrix_modulus_GPa": {"unit": "GPa", "default": 3.0, "min": 0.5, "max": 100.0},
		"fiber_modulus_GPa": {"unit": "GPa", "default": 230.0, "min": 50.0, "max": 500.0},
	},
	"hall_petch": {
		"sigma0_MPa": {"unit": "MPa", "default": 50.0, "min": 10.0, "max": 500.0},
		"k_constant": {"unit": "MPa·√m", "default": 0.5, "min": 0.05, "max": 2.0},
		"grain_min_um": {"unit": "微米", "default": 0.1, "min": 0.01, "max": 1.0},
		"grain_max_um": {"unit": "微米", "default": 100.0, "min": 1.0, "max": 1000.0},
	},
	"fick_diffusion": {
		"surface_concentration": {"unit": "mol/m³", "default": 1.0, "min": 0.1, "max": 100.0},
		"diffusivity": {"unit": "m²/s", "default": 1e-11, "min": 1e-15, "max": 1e-8},
		"time_s": {"unit": "秒", "default": 3600.0, "min": 1.0, "max": 1000000.0},
		"x_max_mm": {"unit": "毫米", "default": 2.0, "min": 0.1, "max": 50.0},
	},
	"gibbs_phase_rule": {
		"components": {"unit": "个", "default": 2.0, "min": 1.0, "max": 10.0},
		"phases_max": {"unit": "个", "default": 5.0, "min": 2.0, "max": 10.0},
	},
	"lever_rule": {
		"alpha_composition": {"unit": "%", "default": 10.0, "min": 0.0, "max": 50.0},
		"beta_composition": {"unit": "%", "default": 90.0, "min": 50.0, "max": 100.0},
	},
	"crystal_density": {
		"atoms_per_cell": {"unit": "个", "default": 4.0, "min": 1.0, "max": 16.0},
		"cell_volume_m3": {"unit": "m³", "default": 6.6e-29, "min": 1e-30, "max": 1e-27},
		"molar_mass_min": {"unit": "g/mol", "default": 20.0, "min": 1.0, "max": 100.0},
		"molar_mass_max": {"unit": "g/mol", "default": 200.0, "min": 100.0, "max": 500.0},
	},
	"thermal_diffusivity": {
		"density": {"unit": "kg/m³", "default": 7800.0, "min": 100.0, "max": 20000.0},
		"specific_heat": {"unit": "J/(kg·K)", "default": 450.0, "min": 100.0, "max": 5000.0},
		"conductivity_max": {"unit": "W/(m·K)", "default": 400.0, "min": 1.0, "max": 1000.0},
	},
	"creep_rate": {
		"a_constant": {"unit": "无量纲", "default": 1e-12, "min": 1e-20, "max": 1e-6},
		"n_exponent": {"unit": "无量纲", "default": 5.0, "min": 1.0, "max": 10.0},
		"activation_energy_kj": {"unit": "kJ/mol", "default": 300.0, "min": 50.0, "max": 500.0},
		"temperature_K": {"unit": "开尔文", "default": 1000.0, "min": 300.0, "max": 2000.0},
		"stress_min_MPa": {"unit": "MPa", "default": 10.0, "min": 1.0, "max": 100.0},
		"stress_max_MPa": {"unit": "MPa", "default": 200.0, "min": 100.0, "max": 1000.0},
	},
	"ductile_brittle": {
		"upper_shelf_J": {"unit": "焦耳", "default": 200.0, "min": 10.0, "max": 500.0},
		"lower_shelf_J": {"unit": "焦耳", "default": 20.0, "min": 0.0, "max": 100.0},
		"transition_temp_C": {"unit": "摄氏度", "default": 0.0, "min": -100.0, "max": 100.0},
		"transition_width_C": {"unit": "摄氏度", "default": 20.0, "min": 1.0, "max": 100.0},
		"temp_min_C": {"unit": "摄氏度", "default": -100.0, "min": -200.0, "max": 0.0},
		"temp_max_C": {"unit": "摄氏度", "default": 100.0, "min": 0.0, "max": 300.0},
	},
	"oxidation_growth": {
		"parabolic_constant": {"unit": "m²/s", "default": 1e-13, "min": 1e-17, "max": 1e-10},
		"hours": {"unit": "小时", "default": 100.0, "min": 1.0, "max": 10000.0},
	},
	"intrinsic_carrier": {
		"bandgap_eV": {"unit": "电子伏特", "default": 1.12, "min": 0.1, "max": 5.0},
		"temp_min_K": {"unit": "开尔文", "default": 200.0, "min": 100.0, "max": 300.0},
		"temp_max_K": {"unit": "开尔文", "default": 600.0, "min": 300.0, "max": 1000.0},
	},
	"avrami_transformation": {
		"rate_constant": {"unit": "无量纲", "default": 0.01, "min": 0.0001, "max": 1.0},
		"n_exponent": {"unit": "无量纲", "default": 3.0, "min": 0.5, "max": 5.0},
		"minutes": {"unit": "分钟", "default": 60.0, "min": 1.0, "max": 1000.0},
	},
	"grain_growth": {
		"initial_grain_um": {"unit": "微米", "default": 10.0, "min": 1.0, "max": 100.0},
		"growth_constant": {"unit": "μm²/h", "default": 0.5, "min": 0.01, "max": 100.0},
		"hours": {"unit": "小时", "default": 100.0, "min": 1.0, "max": 10000.0},
	},
	"specific_strength": {
		"density": {"unit": "kg/m³", "default": 4500.0, "min": 100.0, "max": 20000.0},
		"strength_min_MPa": {"unit": "MPa", "default": 200.0, "min": 50.0, "max": 500.0},
		"strength_max_MPa": {"unit": "MPa", "default": 2000.0, "min": 500.0, "max": 5000.0},
	},
	"step_response_first": {
		"gain": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
		"time_constant": {"unit": "秒", "default": 2.0, "min": 0.1, "max": 50.0},
		"seconds": {"unit": "秒", "default": 20.0, "min": 1.0, "max": 200.0},
	},
	"impulse_response_first": {
		"gain": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
		"time_constant": {"unit": "秒", "default": 2.0, "min": 0.1, "max": 50.0},
		"seconds": {"unit": "秒", "default": 15.0, "min": 1.0, "max": 200.0},
	},
	"step_response_second": {
		"natural_freq": {"unit": "rad/s", "default": 2.0, "min": 0.1, "max": 20.0},
		"damping_ratio": {"unit": "无量纲", "default": 0.3, "min": 0.01, "max": 1.0},
		"seconds": {"unit": "秒", "default": 15.0, "min": 1.0, "max": 100.0},
	},
	"overshoot_vs_damping": {
		"zeta_min": {"unit": "无量纲", "default": 0.05, "min": 0.01, "max": 0.5},
		"zeta_max": {"unit": "无量纲", "default": 0.95, "min": 0.5, "max": 0.99},
	},
	"pid_controller": {
		"kp": {"unit": "无量纲", "default": 3.0, "min": 0.0, "max": 50.0},
		"ki": {"unit": "1/s", "default": 0.5, "min": 0.0, "max": 20.0},
		"kd": {"unit": "s", "default": 1.0, "min": 0.0, "max": 20.0},
		"plant_tau": {"unit": "秒", "default": 2.0, "min": 0.1, "max": 50.0},
		"plant_gain": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
		"seconds": {"unit": "秒", "default": 30.0, "min": 5.0, "max": 200.0},
	},
	"root_locus": {
		"pole_a": {"unit": "1/s", "default": 4.0, "min": 0.5, "max": 20.0},
		"gain_max": {"unit": "无量纲", "default": 20.0, "min": 1.0, "max": 100.0},
	},
	"bode_first": {
		"time_constant": {"unit": "秒", "default": 1.0, "min": 0.01, "max": 100.0},
		"w_min": {"unit": "rad/s", "default": 0.01, "min": 0.001, "max": 0.1},
		"w_max": {"unit": "rad/s", "default": 100.0, "min": 10.0, "max": 10000.0},
	},
	"bode_second": {
		"natural_freq": {"unit": "rad/s", "default": 2.0, "min": 0.1, "max": 20.0},
		"damping_ratio": {"unit": "无量纲", "default": 0.2, "min": 0.01, "max": 1.0},
		"w_min": {"unit": "rad/s", "default": 0.05, "min": 0.01, "max": 0.5},
		"w_max": {"unit": "rad/s", "default": 20.0, "min": 1.0, "max": 200.0},
	},
	"nyquist_plot": {
		"w_min": {"unit": "rad/s", "default": 0.05, "min": 0.01, "max": 0.5},
		"w_max": {"unit": "rad/s", "default": 50.0, "min": 5.0, "max": 500.0},
	},
	"stability_margin": {
		"gain_min": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 2.0},
		"gain_max": {"unit": "无量纲", "default": 10.0, "min": 2.0, "max": 50.0},
	},
	"lead_compensator": {
		"alpha_min": {"unit": "无量纲", "default": 1.1, "min": 1.01, "max": 5.0},
		"alpha_max": {"unit": "无量纲", "default": 50.0, "min": 5.0, "max": 200.0},
	},
	"state_space_sim": {
		"x1_initial": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
		"x2_initial": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 10.0},
		"a11": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 10.0},
		"a12": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
		"a21": {"unit": "无量纲", "default": -4.0, "min": -20.0, "max": 20.0},
		"a22": {"unit": "无量纲", "default": -0.6, "min": -10.0, "max": 10.0},
		"seconds": {"unit": "秒", "default": 10.0, "min": 1.0, "max": 100.0},
	},
	"lqr_control": {
		"q_weight": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 100.0},
		"r_weight": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 100.0},
		"x1_initial": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
		"seconds": {"unit": "秒", "default": 8.0, "min": 1.0, "max": 100.0},
	},
	"observer_estimation": {
		"observer_gain": {"unit": "1/s", "default": 3.0, "min": 0.1, "max": 50.0},
		"true_state": {"unit": "无量纲", "default": 1.0, "min": -10.0, "max": 10.0},
		"estimated_state": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 10.0},
		"seconds": {"unit": "秒", "default": 5.0, "min": 1.0, "max": 50.0},
	},
	"integral_windup": {
		"kp": {"unit": "无量纲", "default": 2.0, "min": 0.1, "max": 50.0},
		"ki": {"unit": "1/s", "default": 1.0, "min": 0.1, "max": 20.0},
		"actuator_limit": {"unit": "无量纲", "default": 1.5, "min": 0.5, "max": 10.0},
		"seconds": {"unit": "秒", "default": 20.0, "min": 5.0, "max": 200.0},
	},
	"sine_waveform": {
		"amplitude": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
		"freq_hz": {"unit": "赫兹", "default": 2.0, "min": 0.1, "max": 100.0},
		"phase_deg": {"unit": "度", "default": 0.0, "min": -180.0, "max": 180.0},
		"seconds": {"unit": "秒", "default": 1.0, "min": 0.1, "max": 10.0},
	},
	"fourier_square_wave": {
		"harmonics": {"unit": "个", "default": 10.0, "min": 1.0, "max": 50.0},
	},
	"fft_spectrum": {
		"freq1_hz": {"unit": "赫兹", "default": 5.0, "min": 0.5, "max": 40.0},
		"freq2_hz": {"unit": "赫兹", "default": 20.0, "min": 1.0, "max": 49.0},
	},
	"amplitude_modulation": {
		"carrier_hz": {"unit": "赫兹", "default": 20.0, "min": 5.0, "max": 100.0},
		"message_hz": {"unit": "赫兹", "default": 2.0, "min": 0.1, "max": 10.0},
		"modulation_index": {"unit": "无量纲", "default": 0.8, "min": 0.0, "max": 1.5},
		"seconds": {"unit": "秒", "default": 1.0, "min": 0.1, "max": 10.0},
	},
	"frequency_modulation": {
		"carrier_hz": {"unit": "赫兹", "default": 10.0, "min": 1.0, "max": 100.0},
		"message_hz": {"unit": "赫兹", "default": 1.0, "min": 0.1, "max": 10.0},
		"modulation_index": {"unit": "无量纲", "default": 5.0, "min": 0.1, "max": 20.0},
		"seconds": {"unit": "秒", "default": 1.0, "min": 0.1, "max": 10.0},
	},
	"sampling_theorem": {
		"sampling_rate_hz": {"unit": "赫兹", "default": 100.0, "min": 20.0, "max": 1000.0},
		"signal_min_hz": {"unit": "赫兹", "default": 5.0, "min": 1.0, "max": 50.0},
		"signal_max_hz": {"unit": "赫兹", "default": 150.0, "min": 50.0, "max": 1000.0},
	},
	"butterworth_filter": {
		"cutoff_hz": {"unit": "赫兹", "default": 10.0, "min": 1.0, "max": 500.0},
		"order": {"unit": "阶", "default": 4.0, "min": 1.0, "max": 10.0},
		"freq_min_hz": {"unit": "赫兹", "default": 0.1, "min": 0.01, "max": 10.0},
		"freq_max_hz": {"unit": "赫兹", "default": 1000.0, "min": 100.0, "max": 10000.0},
	},
	"convolution_demo": {
		"pulse_width": {"unit": "无量纲", "default": 20.0, "min": 5.0, "max": 80.0},
	},
	"window_functions": {
	},
	"cross_correlation": {
		"delay_samples": {"unit": "点", "default": 20.0, "min": 1.0, "max": 90.0},
	},
	"moving_average_fir": {
		"window_size": {"unit": "点", "default": 9.0, "min": 3.0, "max": 50.0},
	},
	"short_time_energy": {
		"seconds": {"unit": "秒", "default": 2.0, "min": 0.5, "max": 10.0},
	},
	"noise_filtering": {
	},
	"dft_basics": {
		"freq_hz": {"unit": "赫兹", "default": 8.0, "min": 0.5, "max": 30.0},
	},
	"nyquist_alias": {
		"sampling_rate_hz": {"unit": "kHz", "default": 44.1, "min": 8.0, "max": 96.0},
		"signal_min_hz": {"unit": "kHz", "default": 1.0, "min": 0.5, "max": 10.0},
		"signal_max_hz": {"unit": "kHz", "default": 80.0, "min": 20.0, "max": 200.0},
	},
	"quantization_noise": {
		"bits_max": {"unit": "位", "default": 24.0, "min": 4.0, "max": 32.0},
	},
	"photoelectric_effect": {
		"work_function_eV": {"unit": "eV", "default": 2.3, "min": 0.5, "max": 6.0},
		"freq_min_hz": {"unit": "Hz", "default": 1e14, "min": 1e13, "max": 5e14},
		"freq_max_hz": {"unit": "Hz", "default": 1e15, "min": 5e14, "max": 2e15},
	},
	"de_broglie_wavelength": {
		"mass_kg": {"unit": "kg", "default": 9.11e-31, "min": 1e-34, "max": 1e-24},
		"velocity_min_m_s": {"unit": "m/s", "default": 1000.0, "min": 100.0, "max": 10000.0},
		"velocity_max_m_s": {"unit": "m/s", "default": 1000000.0, "min": 10000.0, "max": 10000000.0},
	},
	"uncertainty_principle": {
		"dp_min": {"unit": "kg·m/s", "default": 1e-27, "min": 1e-30, "max": 1e-25},
		"dp_max": {"unit": "kg·m/s", "default": 1e-22, "min": 1e-25, "max": 1e-19},
	},
	"particle_in_box": {
		"mass_kg": {"unit": "kg", "default": 9.11e-31, "min": 1e-34, "max": 1e-24},
		"length_nm": {"unit": "纳米", "default": 0.5, "min": 0.1, "max": 10.0},
		"level_max": {"unit": "个", "default": 10.0, "min": 2.0, "max": 50.0},
	},
	"hydrogen_spectrum": {
		"level_max": {"unit": "个", "default": 15.0, "min": 5.0, "max": 50.0},
	},
	"wien_displacement": {
		"temp_min_K": {"unit": "K", "default": 500.0, "min": 100.0, "max": 2000.0},
		"temp_max_K": {"unit": "K", "default": 10000.0, "min": 2000.0, "max": 50000.0},
	},
	"quantum_tunneling": {
		"particle_energy_eV": {"unit": "eV", "default": 1.0, "min": 0.1, "max": 10.0},
		"barrier_height_eV": {"unit": "eV", "default": 2.0, "min": 0.5, "max": 20.0},
		"width_max_nm": {"unit": "纳米", "default": 2.0, "min": 0.1, "max": 10.0},
		"mass_kg": {"unit": "kg", "default": 9.11e-31, "min": 1e-34, "max": 1e-24},
	},
	"harmonic_oscillator": {
		"angular_freq": {"unit": "rad/s", "default": 1e15, "min": 1e13, "max": 1e17},
		"level_max": {"unit": "个", "default": 10.0, "min": 2.0, "max": 50.0},
	},
	"wave_packet": {
		"initial_position": {"unit": "无量纲", "default": 0.0, "min": -10.0, "max": 10.0},
		"initial_width": {"unit": "无量纲", "default": 1.0, "min": 0.2, "max": 5.0},
	},
	"harmonic_wavefunction": {
	},
	"hydrogen_wavefunction": {
	},
	"rabi_oscillation": {
		"rabi_frequency": {"unit": "rad/s", "default": 1.0, "min": 0.1, "max": 10.0},
		"seconds": {"unit": "秒", "default": 12.0, "min": 1.0, "max": 60.0},
	},
	"bell_correlation": {
	},
	"fermi_dirac": {
		"chemical_potential_eV": {"unit": "eV", "default": 2.0, "min": 0.0, "max": 5.0},
		"energy_min_eV": {"unit": "eV", "default": 0.0, "min": 0.0, "max": 2.0},
		"energy_max_eV": {"unit": "eV", "default": 4.0, "min": 2.0, "max": 10.0},
	},
	"bose_einstein": {
		"temperature_K": {"unit": "K", "default": 300.0, "min": 10.0, "max": 5000.0},
		"energy_min_eV": {"unit": "eV", "default": 0.001, "min": 0.0001, "max": 0.01},
		"energy_max_eV": {"unit": "eV", "default": 0.5, "min": 0.1, "max": 2.0},
	},
	"compton_scattering": {
	},
	"zeeman_effect": {
		"magnetic_field_max_T": {"unit": "T", "default": 10.0, "min": 0.1, "max": 50.0},
	},
	"photon_number_density": {
		"temp_min_K": {"unit": "K", "default": 100.0, "min": 1.0, "max": 500.0},
		"temp_max_K": {"unit": "K", "default": 5000.0, "min": 500.0, "max": 20000.0},
	},
	"gravity_model": {
		"population_i": {"unit": "人", "default": 1000000.0, "min": 10000.0, "max": 100000000.0},
		"population_j": {"unit": "人", "default": 500000.0, "min": 10000.0, "max": 100000000.0},
		"gravity_constant": {"unit": "无量纲", "default": 1e-6, "min": 1e-9, "max": 1e-3},
		"distance_min_km": {"unit": "km", "default": 50.0, "min": 10.0, "max": 500.0},
		"distance_max_km": {"unit": "km", "default": 1000.0, "min": 100.0, "max": 5000.0},
	},
	"push_pull_factors": {
		"wage_gap_max": {"unit": "倍", "default": 5.0, "min": 1.0, "max": 20.0},
		"elasticity": {"unit": "无量纲", "default": 0.8, "min": 0.1, "max": 3.0},
		"base_rate": {"unit": "%", "default": 0.5, "min": 0.05, "max": 5.0},
	},
	"urbanization_curve": {
		"urbanization_max": {"unit": "%", "default": 80.0, "min": 30.0, "max": 100.0},
		"rate": {"unit": "1/年", "default": 0.05, "min": 0.01, "max": 0.3},
		"midpoint_year": {"unit": "年", "default": 2000.0, "min": 1900.0, "max": 2050.0},
		"years": {"unit": "年", "default": 100.0, "min": 20.0, "max": 300.0},
	},
	"rural_urban_migration": {
		"migration_rate": {"unit": "1/年", "default": 0.03, "min": 0.005, "max": 0.2},
		"rural_initial": {"unit": "万人", "default": 800.0, "min": 10.0, "max": 10000.0},
		"urban_initial": {"unit": "万人", "default": 200.0, "min": 10.0, "max": 10000.0},
		"years": {"unit": "年", "default": 50.0, "min": 5.0, "max": 200.0},
	},
	"migration_network": {
		"flow_constant": {"unit": "无量纲", "default": 0.02, "min": 0.001, "max": 0.5},
		"years": {"unit": "年", "default": 30.0, "min": 5.0, "max": 100.0},
	},
	"distance_decay": {
		"decay_coefficient": {"unit": "1/km", "default": 0.003, "min": 0.0001, "max": 0.05},
		"distance_max_km": {"unit": "km", "default": 2000.0, "min": 100.0, "max": 10000.0},
	},
	"chain_migration": {
		"initial_rate": {"unit": "1/年", "default": 0.02, "min": 0.001, "max": 0.2},
		"network_effect": {"unit": "无量纲", "default": 0.5, "min": 0.0, "max": 3.0},
		"years": {"unit": "年", "default": 30.0, "min": 5.0, "max": 100.0},
	},
	"brain_drain": {
		"wage_gap_max": {"unit": "倍", "default": 8.0, "min": 1.0, "max": 30.0},
		"emigration_max": {"unit": "%", "default": 30.0, "min": 1.0, "max": 80.0},
		"steepness": {"unit": "无量纲", "default": 1.5, "min": 0.1, "max": 5.0},
	},
	"refugee_movement": {
		"crisis_min": {"unit": "级", "default": 1.0, "min": 0.0, "max": 5.0},
		"crisis_max": {"unit": "级", "default": 10.0, "min": 5.0, "max": 10.0},
		"origin_population": {"unit": "万人", "default": 10.0, "min": 1.0, "max": 1000.0},
	},
	"interprovincial_migration": {
		"gdp_min": {"unit": "千元", "default": 20.0, "min": 5.0, "max": 50.0},
		"gdp_max": {"unit": "千元", "default": 120.0, "min": 50.0, "max": 300.0},
		"coefficient": {"unit": "无量纲", "default": 0.15, "min": 0.01, "max": 1.0},
		"intercept": {"unit": "‰", "default": -3.0, "min": -20.0, "max": 10.0},
	},
	"age_migration_profile": {
	},
	"step_migration": {
	},
	"diaspora_growth": {
		"carrying_capacity": {"unit": "万人", "default": 50.0, "min": 1.0, "max": 1000.0},
		"growth_rate": {"unit": "1/年", "default": 0.15, "min": 0.01, "max": 0.5},
		"initial_diaspora": {"unit": "万人", "default": 1.0, "min": 0.1, "max": 100.0},
		"years": {"unit": "年", "default": 50.0, "min": 5.0, "max": 200.0},
	},
	"return_migration": {
		"years_abroad_max": {"unit": "年", "default": 30.0, "min": 5.0, "max": 60.0},
	},
	"climate_migration": {
		"rise_min_cm": {"unit": "cm", "default": 0.0, "min": 0.0, "max": 20.0},
		"rise_max_cm": {"unit": "cm", "default": 100.0, "min": 20.0, "max": 300.0},
		"coastal_population": {"unit": "万人", "default": 100.0, "min": 1.0, "max": 10000.0},
		"sensitivity": {"unit": "无量纲", "default": 0.8, "min": 0.1, "max": 2.0},
	},
	"assimilation_model": {
		"assimilation_rate": {"unit": "1/年", "default": 0.1, "min": 0.01, "max": 0.5},
		"years": {"unit": "年", "default": 40.0, "min": 5.0, "max": 100.0},
	},
	"prisoners_dilemma": {
		"temptation_min": {"unit": "无量纲", "default": 1.0, "min": 1.0, "max": 3.0},
		"temptation_max": {"unit": "无量纲", "default": 5.0, "min": 3.0, "max": 10.0},
		"reward": {"unit": "无量纲", "default": 3.0, "min": 1.0, "max": 10.0},
		"punishment": {"unit": "无量纲", "default": 1.0, "min": 0.0, "max": 10.0},
	},
	"mixed_strategy": {
		"payoff_a": {"unit": "无量纲", "default": 4.0, "min": 1.0, "max": 10.0},
		"param_min": {"unit": "无量纲", "default": 0.0, "min": -5.0, "max": 2.0},
		"param_max": {"unit": "无量纲", "default": 8.0, "min": 3.0, "max": 20.0},
	},
	"chicken_game": {
		"swerve_payoff_min": {"unit": "无量纲", "default": 0.0, "min": -5.0, "max": 2.0},
		"swerve_payoff_max": {"unit": "无量纲", "default": 6.0, "min": 2.0, "max": 10.0},
		"crash_payoff": {"unit": "无量纲", "default": -10.0, "min": -20.0, "max": 0.0},
		"win_payoff": {"unit": "无量纲", "default": 8.0, "min": 1.0, "max": 20.0},
	},
	"stag_hunt": {
		"risk_min": {"unit": "无量纲", "default": 1.0, "min": 0.0, "max": 5.0},
		"risk_max": {"unit": "无量纲", "default": 7.0, "min": 5.0, "max": 15.0},
		"stag_payoff": {"unit": "无量纲", "default": 8.0, "min": 2.0, "max": 20.0},
		"hare_payoff": {"unit": "无量纲", "default": 3.0, "min": 0.0, "max": 10.0},
	},
	"battle_of_sexes": {
		"payoff_a": {"unit": "无量纲", "default": 6.0, "min": 1.0, "max": 10.0},
		"payoff_b": {"unit": "无量纲", "default": 4.0, "min": 1.0, "max": 10.0},
		"param_min": {"unit": "无量纲", "default": 0.0, "min": -5.0, "max": 5.0},
		"param_max": {"unit": "无量纲", "default": 10.0, "min": 5.0, "max": 20.0},
	},
	"ultimatum_game": {
		"threshold_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.3},
		"threshold_max": {"unit": "无量纲", "default": 0.5, "min": 0.3, "max": 1.0},
		"total_amount": {"unit": "元", "default": 100.0, "min": 10.0, "max": 10000.0},
	},
	"dictator_game": {
		"altruism_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.5},
		"altruism_max": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 5.0},
	},
	"public_goods_game": {
		"multiplier_min": {"unit": "倍", "default": 0.1, "min": 0.0, "max": 1.0},
		"multiplier_max": {"unit": "倍", "default": 2.0, "min": 1.0, "max": 5.0},
		"group_size": {"unit": "人", "default": 4.0, "min": 2.0, "max": 20.0},
	},
	"iterated_pd": {
		"rounds": {"unit": "轮", "default": 50.0, "min": 10.0, "max": 500.0},
		"temptation": {"unit": "无量纲", "default": 5.0, "min": 1.0, "max": 10.0},
		"reward": {"unit": "无量纲", "default": 3.0, "min": 1.0, "max": 10.0},
		"punishment": {"unit": "无量纲", "default": 1.0, "min": 0.0, "max": 10.0},
		"sucker": {"unit": "无量纲", "default": 0.0, "min": -5.0, "max": 5.0},
	},
	"replicator_dynamics": {
		"benefit": {"unit": "无量纲", "default": 4.0, "min": 0.5, "max": 20.0},
		"cooperation_cost": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
		"initial_cooperators": {"unit": "无量纲", "default": 0.3, "min": 0.01, "max": 0.99},
		"time": {"unit": "单位", "default": 50.0, "min": 5.0, "max": 200.0},
	},
	"hawk_dove": {
		"resource_value": {"unit": "无量纲", "default": 50.0, "min": 5.0, "max": 200.0},
		"cost_min": {"unit": "无量纲", "default": 10.0, "min": 1.0, "max": 50.0},
		"cost_max": {"unit": "无量纲", "default": 200.0, "min": 50.0, "max": 500.0},
	},
	"coordination_network": {
		"coordination_threshold": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 0.9},
		"benefit": {"unit": "无量纲", "default": 2.0, "min": 0.5, "max": 10.0},
		"initial_a": {"unit": "无量纲", "default": 0.4, "min": 0.01, "max": 0.99},
		"time": {"unit": "单位", "default": 30.0, "min": 5.0, "max": 200.0},
	},
	"auction_first_price": {
		"private_value": {"unit": "元", "default": 100.0, "min": 10.0, "max": 100000.0},
		"bidders_min": {"unit": "人", "default": 2.0, "min": 2.0, "max": 10.0},
		"bidders_max": {"unit": "人", "default": 20.0, "min": 10.0, "max": 100.0},
	},
	"auction_second_price": {
		"private_value": {"unit": "元", "default": 100.0, "min": 10.0, "max": 100000.0},
		"bidders_min": {"unit": "人", "default": 2.0, "min": 2.0, "max": 10.0},
		"bidders_max": {"unit": "人", "default": 20.0, "min": 10.0, "max": 100.0},
	},
	"signaling_game": {
		"high_productivity": {"unit": "无量纲", "default": 100.0, "min": 10.0, "max": 500.0},
		"low_productivity": {"unit": "无量纲", "default": 40.0, "min": 5.0, "max": 200.0},
		"cost_low_min": {"unit": "元/年", "default": 10.0, "min": 1.0, "max": 30.0},
		"cost_low_max": {"unit": "元/年", "default": 80.0, "min": 30.0, "max": 300.0},
	},
	"supply_demand": {
		"demand_intercept": {"unit": "件", "default": 100.0, "min": 10.0, "max": 1000.0},
		"demand_slope": {"unit": "件/元", "default": 2.0, "min": 0.1, "max": 20.0},
		"supply_intercept": {"unit": "件", "default": 0.0, "min": -100.0, "max": 100.0},
		"supply_slope": {"unit": "件/元", "default": 3.0, "min": 0.1, "max": 20.0},
		"price_max": {"unit": "元", "default": 40.0, "min": 5.0, "max": 200.0},
	},
	"price_elasticity": {
		"price_max": {"unit": "元", "default": 50.0, "min": 5.0, "max": 500.0},
		"base_quantity": {"unit": "件", "default": 100.0, "min": 10.0, "max": 10000.0},
	},
	"cobweb_model": {
		"demand_intercept": {"unit": "件", "default": 80.0, "min": 10.0, "max": 500.0},
		"supply_slope": {"unit": "件/元", "default": 2.5, "min": 0.1, "max": 10.0},
		"demand_slope": {"unit": "件/元", "default": 1.0, "min": 0.1, "max": 10.0},
		"initial_price": {"unit": "元", "default": 60.0, "min": 1.0, "max": 200.0},
		"periods": {"unit": "期", "default": 30.0, "min": 5.0, "max": 100.0},
	},
	"solow_growth": {
		"savings_rate": {"unit": "无量纲", "default": 0.3, "min": 0.05, "max": 0.8},
		"capital_share": {"unit": "无量纲", "default": 0.33, "min": 0.1, "max": 0.8},
		"depreciation": {"unit": "1/年", "default": 0.1, "min": 0.01, "max": 0.5},
		"initial_capital": {"unit": "无量纲", "default": 1.0, "min": 0.01, "max": 100.0},
		"years": {"unit": "年", "default": 100.0, "min": 10.0, "max": 300.0},
	},
	"keynesian_multiplier": {
		"mpc_min": {"unit": "无量纲", "default": 0.1, "min": 0.0, "max": 0.5},
		"mpc_max": {"unit": "无量纲", "default": 0.95, "min": 0.5, "max": 0.99},
		"gov_spending": {"unit": "亿元", "default": 100.0, "min": 10.0, "max": 10000.0},
	},
	"is_curve": {
		"autonomous_spending": {"unit": "亿元", "default": 200.0, "min": 10.0, "max": 1000.0},
		"multiplier": {"unit": "无量纲", "default": 2.5, "min": 1.0, "max": 10.0},
		"interest_sensitivity": {"unit": "亿元/%", "default": 20.0, "min": 1.0, "max": 100.0},
		"rate_max": {"unit": "%", "default": 10.0, "min": 1.0, "max": 30.0},
	},
	"phillips_curve": {
		"expected_inflation": {"unit": "%", "default": 2.0, "min": 0.0, "max": 10.0},
		"natural_unemployment": {"unit": "%", "default": 5.0, "min": 2.0, "max": 10.0},
		"coefficient": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 2.0},
		"unemployment_min": {"unit": "%", "default": 1.0, "min": 0.5, "max": 5.0},
		"unemployment_max": {"unit": "%", "default": 12.0, "min": 5.0, "max": 20.0},
	},
	"okun_law": {
		"okun_coefficient": {"unit": "无量纲", "default": 2.0, "min": 1.0, "max": 3.0},
		"natural_unemployment": {"unit": "%", "default": 5.0, "min": 2.0, "max": 10.0},
		"gdp_gap_min": {"unit": "%", "default": -8.0, "min": -15.0, "max": 0.0},
		"gdp_gap_max": {"unit": "%", "default": 8.0, "min": 0.0, "max": 15.0},
	},
	"utility_maximization": {
		"income": {"unit": "元", "default": 100.0, "min": 10.0, "max": 10000.0},
		"alpha": {"unit": "无量纲", "default": 0.4, "min": 0.1, "max": 0.9},
		"price_x_min": {"unit": "元", "default": 1.0, "min": 0.5, "max": 10.0},
		"price_x_max": {"unit": "元", "default": 10.0, "min": 5.0, "max": 100.0},
		"price_y": {"unit": "元", "default": 2.0, "min": 0.5, "max": 20.0},
	},
	"indifference_curve": {
		"utility_level": {"unit": "无量纲", "default": 50.0, "min": 5.0, "max": 500.0},
		"alpha": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 0.9},
		"x_min": {"unit": "件", "default": 1.0, "min": 0.1, "max": 10.0},
		"x_max": {"unit": "件", "default": 100.0, "min": 10.0, "max": 1000.0},
	},
	"lorenz_curve": {
		"gini_param": {"unit": "无量纲", "default": 0.4, "min": 0.0, "max": 3.0},
	},
	"compound_interest": {
		"principal": {"unit": "元", "default": 10000.0, "min": 100.0, "max": 10000000.0},
		"annual_rate": {"unit": "1/年", "default": 0.05, "min": 0.001, "max": 0.5},
		"years": {"unit": "年", "default": 30.0, "min": 1.0, "max": 100.0},
	},
	"net_present_value": {
		"annual_cash_flow": {"unit": "元/年", "default": 1000.0, "min": 100.0, "max": 1000000.0},
		"years": {"unit": "年", "default": 10.0, "min": 1.0, "max": 50.0},
		"initial_investment": {"unit": "元", "default": 5000.0, "min": 100.0, "max": 10000000.0},
		"rate_min": {"unit": "1/年", "default": 0.01, "min": 0.0, "max": 0.1},
		"rate_max": {"unit": "1/年", "default": 0.3, "min": 0.1, "max": 0.5},
	},
	"cost_curves": {
		"fixed_cost": {"unit": "元", "default": 100.0, "min": 1.0, "max": 10000.0},
		"variable_coefficient": {"unit": "元/件", "default": 2.0, "min": 0.1, "max": 50.0},
		"quantity_max": {"unit": "件", "default": 50.0, "min": 10.0, "max": 500.0},
	},
	"monopoly_markup": {
		"elasticity_min": {"unit": "无量纲", "default": 1.1, "min": 1.01, "max": 3.0},
		"elasticity_max": {"unit": "无量纲", "default": 10.0, "min": 3.0, "max": 50.0},
	},
	"pigou_tax": {
		"damage_min": {"unit": "元/单位", "default": 1.0, "min": 0.1, "max": 10.0},
		"damage_max": {"unit": "元/单位", "default": 50.0, "min": 10.0, "max": 200.0},
	},
	"ppp_exchange": {
		"foreign_price": {"unit": "外币", "default": 1.0, "min": 0.1, "max": 10.0},
		"domestic_min": {"unit": "本币", "default": 1.0, "min": 0.5, "max": 5.0},
		"domestic_max": {"unit": "本币", "default": 10.0, "min": 5.0, "max": 50.0},
	},
	"opinion_dynamics": {
		"confidence_bound": {"unit": "无量纲", "default": 0.3, "min": 0.05, "max": 0.9},
		"rounds": {"unit": "轮", "default": 50.0, "min": 10.0, "max": 300.0},
	},
	"threshold_contagion": {
		"steps": {"unit": "步", "default": 100.0, "min": 20.0, "max": 500.0},
	},
	"diffusion_of_innovation": {
		"innovator_rate": {"unit": "1/年", "default": 0.03, "min": 0.001, "max": 0.2},
		"imitator_rate": {"unit": "1/年", "default": 0.38, "min": 0.01, "max": 1.0},
		"population": {"unit": "人", "default": 1000.0, "min": 100.0, "max": 100000.0},
		"years": {"unit": "年", "default": 30.0, "min": 5.0, "max": 100.0},
	},
	"social_influence": {
		"group_max": {"unit": "人", "default": 15.0, "min": 2.0, "max": 50.0},
		"conformity_max": {"unit": "无量纲", "default": 0.37, "min": 0.1, "max": 0.9},
	},
	"segregation_model": {
		"tolerance": {"unit": "无量纲", "default": 0.4, "min": 0.1, "max": 0.9},
		"steps": {"unit": "步", "default": 60.0, "min": 10.0, "max": 300.0},
	},
	"network_closure": {
		"steps": {"unit": "步", "default": 80.0, "min": 10.0, "max": 300.0},
	},
	"status_hierarchy": {
		"exponent": {"unit": "无量纲", "default": 2.0, "min": 1.0, "max": 4.0},
	},
	"collective_action": {
		"group_min": {"unit": "人", "default": 2.0, "min": 2.0, "max": 20.0},
		"group_max": {"unit": "人", "default": 100.0, "min": 20.0, "max": 1000.0},
		"participation_cost": {"unit": "无量纲", "default": 0.3, "min": 0.0, "max": 1.0},
	},
	"rumor_spreading": {
		"spread_rate": {"unit": "1/步", "default": 0.3, "min": 0.05, "max": 1.0},
		"initial_aware": {"unit": "无量纲", "default": 0.01, "min": 0.001, "max": 0.2},
		"steps": {"unit": "步", "default": 60.0, "min": 10.0, "max": 200.0},
	},
	"cultural_drift": {
		"steps": {"unit": "步", "default": 200.0, "min": 20.0, "max": 1000.0},
	},
	"trust_game": {
		"trust_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.5},
		"trust_max": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 1.0},
		"multiplier": {"unit": "倍", "default": 3.0, "min": 1.5, "max": 5.0},
	},
	"social_mobility": {
		"mobility_rate": {"unit": "1/代", "default": 0.2, "min": 0.01, "max": 0.5},
		"generations": {"unit": "代", "default": 40.0, "min": 5.0, "max": 100.0},
	},
	"crime_deterrence": {
		"severity_min": {"unit": "级", "default": 0.0, "min": 0.0, "max": 3.0},
		"severity_max": {"unit": "级", "default": 10.0, "min": 3.0, "max": 20.0},
		"base_crime_rate": {"unit": "‰", "default": 10.0, "min": 1.0, "max": 100.0},
		"elasticity": {"unit": "无量纲", "default": 0.5, "min": 0.05, "max": 2.0},
	},
	"digital_divide": {
		"income_min": {"unit": "千元", "default": 1.0, "min": 0.5, "max": 5.0},
		"income_max": {"unit": "千元", "default": 50.0, "min": 10.0, "max": 200.0},
		"saturation": {"unit": "%", "default": 95.0, "min": 50.0, "max": 100.0},
		"steepness": {"unit": "无量纲", "default": 0.15, "min": 0.01, "max": 1.0},
	},
	"household_size": {
		"urbanization_min": {"unit": "%", "default": 20.0, "min": 0.0, "max": 50.0},
		"urbanization_max": {"unit": "%", "default": 90.0, "min": 50.0, "max": 100.0},
		"rural_household": {"unit": "人", "default": 4.5, "min": 2.0, "max": 8.0},
		"urban_household": {"unit": "人", "default": 2.6, "min": 1.0, "max": 5.0},
	},
	"social_capital": {
		"density_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 0.3},
		"density_max": {"unit": "无量纲", "default": 1.0, "min": 0.3, "max": 1.0},
	},
	"greenshields_model": {
		"free_speed_kmh": {"unit": "km/h", "default": 100.0, "min": 20.0, "max": 140.0},
		"jam_density": {"unit": "辆/km", "default": 120.0, "min": 50.0, "max": 300.0},
	},
	"car_following": {
		"free_speed_m_s": {"unit": "m/s", "default": 20.0, "min": 5.0, "max": 40.0},
		"acceleration": {"unit": "m/s²", "default": 2.0, "min": 0.5, "max": 5.0},
		"deceleration": {"unit": "m/s²", "default": 3.0, "min": 0.5, "max": 8.0},
		"seconds": {"unit": "秒", "default": 30.0, "min": 5.0, "max": 120.0},
	},
	"traffic_fundamental": {
		"max_flow": {"unit": "辆/h", "default": 2000.0, "min": 500.0, "max": 5000.0},
		"critical_density": {"unit": "辆/km", "default": 30.0, "min": 10.0, "max": 60.0},
		"jam_density": {"unit": "辆/km", "default": 120.0, "min": 50.0, "max": 300.0},
	},
	"bottleneck_queue": {
		"arrival_rate": {"unit": "辆/h", "default": 1800.0, "min": 500.0, "max": 5000.0},
		"capacity": {"unit": "辆/h", "default": 1500.0, "min": 500.0, "max": 4000.0},
		"minutes": {"unit": "分钟", "default": 60.0, "min": 5.0, "max": 300.0},
	},
	"trip_generation": {
		"population_min": {"unit": "人", "default": 1000.0, "min": 100.0, "max": 10000.0},
		"population_max": {"unit": "人", "default": 100000.0, "min": 10000.0, "max": 1000000.0},
		"trip_rate": {"unit": "次/人·日", "default": 2.5, "min": 0.5, "max": 5.0},
	},
	"modal_split": {
		"time_diff_min": {"unit": "分钟", "default": -20.0, "min": -60.0, "max": 0.0},
		"time_diff_max": {"unit": "分钟", "default": 20.0, "min": 0.0, "max": 60.0},
		"sensitivity": {"unit": "无量纲", "default": 0.15, "min": 0.01, "max": 1.0},
	},
	"braess_paradox": {
		"demand_min": {"unit": "百辆", "default": 1.0, "min": 1.0, "max": 5.0},
		"demand_max": {"unit": "百辆", "default": 10.0, "min": 5.0, "max": 20.0},
	},
	"user_equilibrium": {
		"demand_min": {"unit": "辆/h", "default": 100.0, "min": 10.0, "max": 500.0},
		"demand_max": {"unit": "辆/h", "default": 2000.0, "min": 500.0, "max": 5000.0},
	},
	"transit_frequency": {
		"headway_max_min": {"unit": "分钟", "default": 30.0, "min": 5.0, "max": 60.0},
	},
	"congestion_pricing": {
		"demand_min": {"unit": "辆/h", "default": 500.0, "min": 100.0, "max": 2000.0},
		"demand_max": {"unit": "辆/h", "default": 5000.0, "min": 2000.0, "max": 10000.0},
		"capacity": {"unit": "辆/h", "default": 3000.0, "min": 1000.0, "max": 6000.0},
	},
	"parking_demand": {
		"trip_rate_min": {"unit": "次/人·日", "default": 0.5, "min": 0.1, "max": 2.0},
		"trip_rate_max": {"unit": "次/人·日", "default": 5.0, "min": 2.0, "max": 10.0},
		"area_km2": {"unit": "km²", "default": 10.0, "min": 1.0, "max": 100.0},
	},
	"pedestrian_flow": {
		"free_speed_m_s": {"unit": "m/s", "default": 1.4, "min": 0.8, "max": 2.0},
		"jam_density": {"unit": "人/m²", "default": 5.4, "min": 3.0, "max": 10.0},
	},
	"signal_timing": {
		"flow_min": {"unit": "辆/h", "default": 200.0, "min": 50.0, "max": 1000.0},
		"flow_max": {"unit": "辆/h", "default": 2000.0, "min": 1000.0, "max": 5000.0},
	},
	"accident_risk": {
		"speed_min_kmh": {"unit": "km/h", "default": 30.0, "min": 10.0, "max": 80.0},
		"speed_max_kmh": {"unit": "km/h", "default": 160.0, "min": 80.0, "max": 300.0},
		"power_exponent": {"unit": "无量纲", "default": 4.0, "min": 1.0, "max": 6.0},
	},
	"last_mile_logistics": {
		"density_min_km2": {"unit": "人/km²", "default": 100.0, "min": 10.0, "max": 1000.0},
		"density_max_km2": {"unit": "人/km²", "default": 10000.0, "min": 1000.0, "max": 50000.0},
		"fixed_route_cost": {"unit": "元", "default": 200.0, "min": 10.0, "max": 1000.0},
	},
	"black_scholes": {
		"strike_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
		"risk_free_rate": {"unit": "1/年", "default": 0.03, "min": 0.0, "max": 0.2},
		"volatility": {"unit": "1/√年", "default": 0.25, "min": 0.05, "max": 1.0},
		"maturity_years": {"unit": "年", "default": 1.0, "min": 0.1, "max": 10.0},
		"spot_min": {"unit": "元", "default": 50.0, "min": 10.0, "max": 100.0},
		"spot_max": {"unit": "元", "default": 200.0, "min": 100.0, "max": 1000.0},
	},
	"option_payoff": {
		"strike_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
		"premium": {"unit": "元", "default": 5.0, "min": 0.1, "max": 100.0},
		"spot_min": {"unit": "元", "default": 60.0, "min": 10.0, "max": 100.0},
		"spot_max": {"unit": "元", "default": 140.0, "min": 100.0, "max": 500.0},
	},
	"binomial_tree": {
		"strike_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
		"spot_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
		"risk_free_rate": {"unit": "1/年", "default": 0.03, "min": 0.0, "max": 0.2},
		"volatility": {"unit": "1/√年", "default": 0.25, "min": 0.05, "max": 1.0},
		"maturity_years": {"unit": "年", "default": 1.0, "min": 0.1, "max": 10.0},
		"steps_max": {"unit": "步", "default": 100.0, "min": 10.0, "max": 500.0},
	},
	"portfolio_frontier": {
		"return1": {"unit": "1/年", "default": 0.10, "min": 0.01, "max": 0.5},
		"return2": {"unit": "1/年", "default": 0.18, "min": 0.01, "max": 0.5},
		"std1": {"unit": "1/√年", "default": 0.15, "min": 0.02, "max": 0.8},
		"std2": {"unit": "1/√年", "default": 0.30, "min": 0.02, "max": 0.8},
		"correlation": {"unit": "无量纲", "default": 0.2, "min": -0.9, "max": 0.9},
	},
	"capm": {
		"risk_free_rate": {"unit": "1/年", "default": 0.03, "min": 0.0, "max": 0.1},
		"market_return": {"unit": "1/年", "default": 0.10, "min": 0.03, "max": 0.3},
		"beta_min": {"unit": "无量纲", "default": 0.0, "min": 0.0, "max": 1.0},
		"beta_max": {"unit": "无量纲", "default": 2.5, "min": 1.0, "max": 5.0},
	},
	"bond_pricing": {
		"face_value": {"unit": "元", "default": 1000.0, "min": 100.0, "max": 100000.0},
		"coupon_rate": {"unit": "1/年", "default": 0.05, "min": 0.0, "max": 0.2},
		"years": {"unit": "年", "default": 10.0, "min": 1.0, "max": 50.0},
		"yield_min": {"unit": "1/年", "default": 0.01, "min": 0.0, "max": 0.1},
		"yield_max": {"unit": "1/年", "default": 0.15, "min": 0.05, "max": 0.3},
	},
	"duration_convexity": {
		"face_value": {"unit": "元", "default": 1000.0, "min": 100.0, "max": 100000.0},
		"coupon_rate": {"unit": "1/年", "default": 0.05, "min": 0.0, "max": 0.2},
		"years": {"unit": "年", "default": 10.0, "min": 1.0, "max": 50.0},
		"current_yield": {"unit": "1/年", "default": 0.05, "min": 0.01, "max": 0.2},
		"yield_change_max": {"unit": "1/年", "default": 0.03, "min": 0.005, "max": 0.1},
	},
	"annuity_pv": {
		"payment": {"unit": "元/年", "default": 10000.0, "min": 1000.0, "max": 1000000.0},
		"years": {"unit": "年", "default": 20.0, "min": 1.0, "max": 100.0},
		"rate_min": {"unit": "1/年", "default": 0.01, "min": 0.001, "max": 0.1},
		"rate_max": {"unit": "1/年", "default": 0.2, "min": 0.05, "max": 0.5},
	},
	"value_at_risk": {
		"portfolio_value": {"unit": "元", "default": 1000000.0, "min": 10000.0, "max": 100000000.0},
		"volatility": {"unit": "1/天", "default": 0.02, "min": 0.001, "max": 0.2},
		"confidence_min": {"unit": "无量纲", "default": 0.90, "min": 0.8, "max": 0.95},
		"confidence_max": {"unit": "无量纲", "default": 0.999, "min": 0.95, "max": 0.9999},
	},
	"sharpe_ratio": {
		"return1": {"unit": "1/年", "default": 0.12, "min": 0.01, "max": 0.5},
		"return2": {"unit": "1/年", "default": 0.20, "min": 0.01, "max": 0.5},
		"std1": {"unit": "1/√年", "default": 0.18, "min": 0.02, "max": 0.8},
		"std2": {"unit": "1/√年", "default": 0.35, "min": 0.02, "max": 0.8},
		"risk_free_rate": {"unit": "1/年", "default": 0.03, "min": 0.0, "max": 0.1},
		"correlation": {"unit": "无量纲", "default": 0.3, "min": -0.9, "max": 0.9},
	},
	"geometric_brownian": {
		"spot_price": {"unit": "元", "default": 100.0, "min": 1.0, "max": 10000.0},
		"drift": {"unit": "1/年", "default": 0.08, "min": -0.2, "max": 0.5},
		"volatility": {"unit": "1/√年", "default": 0.25, "min": 0.05, "max": 1.0},
		"years": {"unit": "年", "default": 2.0, "min": 0.5, "max": 10.0},
	},
	"monte_carlo_option": {
		"spot_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
		"strike_price": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
		"risk_free_rate": {"unit": "1/年", "default": 0.03, "min": 0.0, "max": 0.2},
		"volatility": {"unit": "1/√年", "default": 0.25, "min": 0.05, "max": 1.0},
		"maturity_years": {"unit": "年", "default": 1.0, "min": 0.1, "max": 10.0},
		"n_max": {"unit": "次", "default": 50000.0, "min": 1000.0, "max": 500000.0},
	},
	"interest_rate_swap": {
		"notional": {"unit": "元", "default": 10000000.0, "min": 100000.0, "max": 1000000000.0},
		"fixed_rate": {"unit": "1/年", "default": 0.04, "min": 0.01, "max": 0.15},
		"years": {"unit": "年", "default": 5.0, "min": 1.0, "max": 30.0},
		"float_min": {"unit": "1/年", "default": 0.01, "min": 0.0, "max": 0.05},
		"float_max": {"unit": "1/年", "default": 0.10, "min": 0.05, "max": 0.2},
	},
	"loan_amortization": {
		"principal": {"unit": "元", "default": 1000000.0, "min": 10000.0, "max": 100000000.0},
		"annual_rate": {"unit": "1/年", "default": 0.045, "min": 0.01, "max": 0.3},
		"months": {"unit": "月", "default": 360.0, "min": 12.0, "max": 600.0},
	},
	"dividend_discount": {
		"dividend": {"unit": "元", "default": 2.0, "min": 0.1, "max": 100.0},
		"required_return": {"unit": "1/年", "default": 0.10, "min": 0.05, "max": 0.3},
		"growth_min": {"unit": "1/年", "default": 0.0, "min": 0.0, "max": 0.05},
		"growth_max": {"unit": "1/年", "default": 0.095, "min": 0.05, "max": 0.15},
	},
	"credit_spread": {
		"recovery_rate": {"unit": "无量纲", "default": 0.4, "min": 0.0, "max": 0.9},
		"default_prob_min": {"unit": "1/年", "default": 0.001, "min": 0.0001, "max": 0.01},
		"default_prob_max": {"unit": "1/年", "default": 0.3, "min": 0.05, "max": 0.5},
	},
	"gutenberg_richter": {
		"a_value": {"unit": "无量纲", "default": 6.0, "min": 3.0, "max": 9.0},
		"b_value": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 1.5},
		"magnitude_min": {"unit": "级", "default": 2.0, "min": 0.0, "max": 5.0},
		"magnitude_max": {"unit": "级", "default": 8.0, "min": 5.0, "max": 9.0},
	},
	"richter_energy": {
		"magnitude_min": {"unit": "级", "default": 2.0, "min": 0.0, "max": 5.0},
		"magnitude_max": {"unit": "级", "default": 9.0, "min": 5.0, "max": 9.0},
	},
	"seismic_wave_speed": {
		"bulk_modulus_GPa": {"unit": "GPa", "default": 80.0, "min": 10.0, "max": 200.0},
		"shear_modulus_GPa": {"unit": "GPa", "default": 40.0, "min": 5.0, "max": 150.0},
		"density_min": {"unit": "kg/m³", "default": 2000.0, "min": 1000.0, "max": 3000.0},
		"density_max": {"unit": "kg/m³", "default": 4000.0, "min": 3000.0, "max": 6000.0},
	},
	"ocean_floor_subsidence": {
		"age_max_myr": {"unit": "百万年", "default": 100.0, "min": 10.0, "max": 180.0},
	},
	"geothermal_gradient": {
		"surface_temp_C": {"unit": "°C", "default": 15.0, "min": 0.0, "max": 40.0},
		"gradient_C_km": {"unit": "°C/km", "default": 25.0, "min": 5.0, "max": 60.0},
		"depth_max_km": {"unit": "km", "default": 5.0, "min": 1.0, "max": 20.0},
	},
	"groundwater_drawdown": {
		"pumping_rate": {"unit": "m³/天", "default": 1000.0, "min": 100.0, "max": 10000.0},
		"transmissivity": {"unit": "m²/天", "default": 500.0, "min": 10.0, "max": 5000.0},
		"distance_min_m": {"unit": "米", "default": 10.0, "min": 1.0, "max": 100.0},
		"distance_max_m": {"unit": "米", "default": 1000.0, "min": 100.0, "max": 5000.0},
	},
	"soil_erosion": {
		"rainfall_factor": {"unit": "无量纲", "default": 100.0, "min": 10.0, "max": 500.0},
		"erodibility": {"unit": "无量纲", "default": 0.3, "min": 0.05, "max": 0.8},
		"slope_factor_min": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 5.0},
		"slope_factor_max": {"unit": "无量纲", "default": 20.0, "min": 5.0, "max": 100.0},
		"cover_factor": {"unit": "无量纲", "default": 0.5, "min": 0.01, "max": 1.0},
	},
	"chemical_weathering": {
		"temp_min_C": {"unit": "°C", "default": 0.0, "min": -10.0, "max": 10.0},
		"temp_max_C": {"unit": "°C", "default": 40.0, "min": 10.0, "max": 60.0},
		"base_rate": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
		"sensitivity": {"unit": "1/°C", "default": 0.08, "min": 0.01, "max": 0.3},
	},
	"atmospheric_lapse": {
		"sea_level_temp_C": {"unit": "°C", "default": 25.0, "min": 0.0, "max": 40.0},
		"lapse_rate": {"unit": "°C/km", "default": 6.5, "min": 3.0, "max": 10.0},
		"altitude_max_km": {"unit": "km", "default": 12.0, "min": 1.0, "max": 20.0},
	},
	"peak_discharge": {
		"runoff_coefficient": {"unit": "无量纲", "default": 0.6, "min": 0.1, "max": 1.0},
		"rainfall_intensity": {"unit": "mm/h", "default": 50.0, "min": 5.0, "max": 200.0},
		"area_min_km2": {"unit": "km²", "default": 1.0, "min": 0.5, "max": 10.0},
		"area_max_km2": {"unit": "km²", "default": 500.0, "min": 10.0, "max": 10000.0},
	},
	"glacier_mass_balance": {
		"equilibrium_altitude_m": {"unit": "米", "default": 3000.0, "min": 1000.0, "max": 5000.0},
		"balance_gradient": {"unit": "1/年", "default": 0.005, "min": 0.001, "max": 0.02},
		"altitude_min_m": {"unit": "米", "default": 2000.0, "min": 500.0, "max": 3000.0},
		"altitude_max_m": {"unit": "米", "default": 4000.0, "min": 3000.0, "max": 6000.0},
	},
	"isostatic_rebound": {
		"total_rebound_m": {"unit": "米", "default": 300.0, "min": 10.0, "max": 1000.0},
		"relaxation_time_yr": {"unit": "年", "default": 3000.0, "min": 500.0, "max": 10000.0},
		"years": {"unit": "年", "default": 15000.0, "min": 1000.0, "max": 50000.0},
	},
	"sediment_transport": {
		"velocity_min_m_s": {"unit": "m/s", "default": 0.3, "min": 0.1, "max": 1.0},
		"velocity_max_m_s": {"unit": "m/s", "default": 2.0, "min": 1.0, "max": 5.0},
		"coefficient": {"unit": "无量纲", "default": 0.01, "min": 0.001, "max": 0.1},
		"exponent": {"unit": "无量纲", "default": 4.0, "min": 2.0, "max": 6.0},
	},
	"aquifer_recharge": {
		"rainfall_min_mm": {"unit": "mm", "default": 100.0, "min": 10.0, "max": 500.0},
		"rainfall_max_mm": {"unit": "mm", "default": 2000.0, "min": 500.0, "max": 5000.0},
		"infiltration_coefficient": {"unit": "无量纲", "default": 0.25, "min": 0.05, "max": 0.8},
	},
	"magma_cooling": {
		"thickness_min_m": {"unit": "米", "default": 10.0, "min": 1.0, "max": 100.0},
		"thickness_max_m": {"unit": "米", "default": 1000.0, "min": 100.0, "max": 10000.0},
		"diffusivity": {"unit": "m²/s", "default": 1e-6, "min": 1e-7, "max": 1e-5},
	},
	"isotope_fractionation": {
		"temp_min_C": {"unit": "°C", "default": 0.0, "min": -10.0, "max": 10.0},
		"temp_max_C": {"unit": "°C", "default": 30.0, "min": 10.0, "max": 50.0},
	},
	"orbital_velocity": {
		"central_mass": {"unit": "kg", "default": 1.989e30, "min": 1e22, "max": 1e42},
		"radius_min_au": {"unit": "AU", "default": 0.1, "min": 0.01, "max": 1.0},
		"radius_max_au": {"unit": "AU", "default": 50.0, "min": 1.0, "max": 500.0},
	},
	"hill_sphere": {
		"semi_major_au": {"unit": "AU", "default": 1.0, "min": 0.1, "max": 100.0},
		"mass_ratio_min": {"unit": "无量纲", "default": 1e-6, "min": 1e-9, "max": 1e-4},
		"mass_ratio_max": {"unit": "无量纲", "default": 0.01, "min": 0.001, "max": 0.1},
	},
	"stellar_magnitude": {
		"absolute_magnitude": {"unit": "等", "default": 4.8, "min": -10.0, "max": 15.0},
		"distance_min_pc": {"unit": "pc", "default": 1.0, "min": 0.1, "max": 10.0},
		"distance_max_pc": {"unit": "pc", "default": 10000.0, "min": 100.0, "max": 100000.0},
	},
	"parallax_distance": {
		"parallax_min": {"unit": "角秒", "default": 0.001, "min": 0.0001, "max": 0.01},
		"parallax_max": {"unit": "角秒", "default": 1.0, "min": 0.01, "max": 2.0},
	},
	"hr_main_sequence": {
		"mass_min": {"unit": "M☉", "default": 0.5, "min": 0.1, "max": 1.0},
		"mass_max": {"unit": "M☉", "default": 30.0, "min": 1.0, "max": 100.0},
	},
	"stellar_lifetime": {
		"mass_min": {"unit": "M☉", "default": 0.5, "min": 0.1, "max": 1.0},
		"mass_max": {"unit": "M☉", "default": 30.0, "min": 1.0, "max": 100.0},
	},
	"schwarzschild_radius": {
		"mass_min_solar": {"unit": "M☉", "default": 1.0, "min": 0.1, "max": 10.0},
		"mass_max_solar": {"unit": "M☉", "default": 1e9, "min": 1e4, "max": 1e10},
	},
	"hubble_law": {
		"hubble_constant": {"unit": "km/s/Mpc", "default": 70.0, "min": 50.0, "max": 100.0},
		"distance_max_mpc": {"unit": "Mpc", "default": 500.0, "min": 10.0, "max": 5000.0},
	},
	"cosmological_redshift": {
		"velocity_min_km_s": {"unit": "km/s", "default": 1000.0, "min": 100.0, "max": 10000.0},
		"velocity_max_km_s": {"unit": "km/s", "default": 200000.0, "min": 10000.0, "max": 250000.0},
	},
	"scale_factor": {
		"years_gyr": {"unit": "十亿年", "default": 13.8, "min": 5.0, "max": 30.0},
	},
	"roche_limit": {
		"planet_radius_km": {"unit": "km", "default": 6371.0, "min": 1000.0, "max": 100000.0},
		"density_ratio_min": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 1.0},
		"density_ratio_max": {"unit": "无量纲", "default": 5.0, "min": 1.0, "max": 10.0},
	},
	"tidal_force": {
		"distance_min_km": {"unit": "km", "default": 10000.0, "min": 1000.0, "max": 50000.0},
		"distance_max_km": {"unit": "km", "default": 100000.0, "min": 50000.0, "max": 1000000.0},
	},
	"synodic_period": {
		"inner_period_days": {"unit": "天", "default": 365.25, "min": 10.0, "max": 1000.0},
		"outer_min_days": {"unit": "天", "default": 400.0, "min": 100.0, "max": 1000.0},
		"outer_max_days": {"unit": "天", "default": 2000.0, "min": 1000.0, "max": 10000.0},
	},
	"habitable_zone": {
		"luminosity_min": {"unit": "L☉", "default": 0.1, "min": 0.01, "max": 1.0},
		"luminosity_max": {"unit": "L☉", "default": 5.0, "min": 1.0, "max": 20.0},
	},
	"radial_velocity_method": {
		"planet_mass_min": {"unit": "木星质量", "default": 0.1, "min": 0.01, "max": 1.0},
		"planet_mass_max": {"unit": "木星质量", "default": 10.0, "min": 1.0, "max": 20.0},
		"star_mass": {"unit": "M☉", "default": 1.0, "min": 0.1, "max": 3.0},
		"orbital_period_days": {"unit": "天", "default": 365.25, "min": 1.0, "max": 36525.0},
	},
	"supernova_light_curve": {
		"peak_luminosity": {"unit": "无量纲", "default": 1e9, "min": 1e6, "max": 1e12},
		"decay_rate": {"unit": "1/天", "default": 0.05, "min": 0.01, "max": 0.2},
		"days": {"unit": "天", "default": 200.0, "min": 20.0, "max": 500.0},
	},
	"prospect_theory": {
		"alpha": {"unit": "无量纲", "default": 0.88, "min": 0.5, "max": 1.0},
		"loss_aversion": {"unit": "无量纲", "default": 2.25, "min": 1.0, "max": 4.0},
		"outcome_min": {"unit": "元", "default": -100.0, "min": -1000.0, "max": 0.0},
		"outcome_max": {"unit": "元", "default": 100.0, "min": 0.0, "max": 1000.0},
	},
	"probability_weighting": {
		"weight_gamma": {"unit": "无量纲", "default": 0.65, "min": 0.3, "max": 1.0},
	},
	"loss_aversion": {
		"lambda_min": {"unit": "无量纲", "default": 1.0, "min": 0.5, "max": 2.0},
		"lambda_max": {"unit": "无量纲", "default": 4.0, "min": 2.0, "max": 6.0},
		"gain_amount": {"unit": "元", "default": 100.0, "min": 10.0, "max": 10000.0},
	},
	"delay_discounting": {
		"discount_rate": {"unit": "1/天", "default": 0.05, "min": 0.001, "max": 0.5},
		"delay_max_days": {"unit": "天", "default": 365.0, "min": 10.0, "max": 3650.0},
	},
	"weber_fechner": {
		"stimulus_min": {"unit": "无量纲", "default": 1.0, "min": 0.1, "max": 10.0},
		"stimulus_max": {"unit": "无量纲", "default": 1000.0, "min": 100.0, "max": 100000.0},
		"k_constant": {"unit": "无量纲", "default": 10.0, "min": 1.0, "max": 50.0},
	},
	"stevens_power_law": {
		"stimulus_max": {"unit": "无量纲", "default": 100.0, "min": 10.0, "max": 1000.0},
		"exponent": {"unit": "无量纲", "default": 0.5, "min": 0.1, "max": 2.0},
		"k_constant": {"unit": "无量纲", "default": 2.0, "min": 0.5, "max": 10.0},
	},
	"ebbinghaus_forgetting": {
		"memory_strength": {"unit": "天", "default": 10.0, "min": 1.0, "max": 100.0},
		"days": {"unit": "天", "default": 30.0, "min": 5.0, "max": 365.0},
	},
	"learning_curve": {
		"trials": {"unit": "次", "default": 50.0, "min": 10.0, "max": 500.0},
		"learning_rate": {"unit": "1/次", "default": 0.3, "min": 0.01, "max": 1.0},
		"asymptote": {"unit": "无量纲", "default": 100.0, "min": 10.0, "max": 1000.0},
	},
	"signal_detection": {
		"d_prime": {"unit": "无量纲", "default": 1.5, "min": 0.0, "max": 4.0},
	},
	"anchoring_effect": {
		"anchor_min": {"unit": "元", "default": 0.0, "min": 0.0, "max": 100.0},
		"anchor_max": {"unit": "元", "default": 200.0, "min": 100.0, "max": 1000.0},
		"true_value": {"unit": "元", "default": 100.0, "min": 10.0, "max": 1000.0},
		"anchor_weight": {"unit": "无量纲", "default": 0.5, "min": 0.0, "max": 1.0},
	},
	"cognitive_load": {
		"load_max": {"unit": "无量纲", "default": 10.0, "min": 2.0, "max": 20.0},
		"capacity": {"unit": "无量纲", "default": 5.0, "min": 1.0, "max": 15.0},
	},
	"risk_perception": {
		"actual_min": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 1.0},
		"actual_max": {"unit": "无量纲", "default": 10.0, "min": 1.0, "max": 100.0},
		"alpha": {"unit": "无量纲", "default": 0.7, "min": 0.3, "max": 1.2},
	},
	"framing_effect": {
		"gain_frame_share": {"unit": "无量纲", "default": 0.72, "min": 0.3, "max": 0.95},
		"loss_frame_share": {"unit": "无量纲", "default": 0.28, "min": 0.05, "max": 0.7},
	},
	"stroop_effect": {
		"interference_max": {"unit": "%", "default": 100.0, "min": 10.0, "max": 200.0},
		"base_reaction_time": {"unit": "ms", "default": 400.0, "min": 100.0, "max": 1000.0},
	},
	"working_memory": {
		"list_max": {"unit": "项", "default": 15.0, "min": 5.0, "max": 30.0},
		"capacity": {"unit": "项", "default": 7.0, "min": 3.0, "max": 12.0},
	},
	"emotional_contagion": {
		"transmission_rate": {"unit": "1/步", "default": 0.3, "min": 0.05, "max": 1.0},
		"initial_positive": {"unit": "无量纲", "default": 0.1, "min": 0.01, "max": 0.5},
		"steps": {"unit": "步", "default": 50.0, "min": 10.0, "max": 200.0},
	},
}

const CURVE_COLORS := [Color("65c7f7"), Color("f5bd55"), Color("ff758f"), Color("7cf58f")]

var seed_label: Label
var env: Environment
var bg_rect: TextureRect
var result_label: Label
var result_plot: Control
var concl_explain: Label
var concl_use: Label
var wb_back: Button
var wb_home: Button
var wb_proj_head: Label
var wb_new_folder: Button
var wb_pick: Button
var wb_save: Button
var catalog_back: Button
var _zh_model: Dictionary = {}
var _last_uses: Array = []
var cpl_btn: Button
var _zh_param: Dictionary = {}
var _i18n_labels: Array = []
var concl_header: Label
var param_box: VBoxContainer
var splash: Control
var splash_atom: Control
var splash_tex: TextureRect
var splash_time := 0.0
var splash_done := false
var splash_fade_start := -1.0
var title_fix_frames := 0
var title_done := false
var plot_view_start := 0.0
var plot_view_end := 1.0
var plot_mouse := Vector2.ZERO
var plot_hover := false
var plot_dragging := false
var plot_drag_x := 0.0
var plot_bands: Array = []
var plot_inner_x := 50.0
var plot_inner_w := 400.0
var lang_select: OptionButton
var home_title: Label
var home_subtitle: Label
var home_enter: Button
var catalog_title_l: Label
var catalog_subtitle_l: Label
var catalog_enter: Button
var search_btn_ref: Button
var work_title: Label
var run_button: Button
var flow_title: Label
var curves_title: Label
var toast_label: Label
var palette_overlay: Control
var palette_visible := false
var param_history: Dictionary = {}
var _loading_params := false

func _process(delta: float) -> void:
	_update_plot_hover()
	if splash == null or splash_done:
		return
	splash_time += delta
	if splash_fade_start >= 0.0:
		splash_fade_start += delta
		if splash_fade_start >= 0.7:
			splash.visible = false
			splash_done = true
			return
	var logo_alpha := clampf(splash_time / 3.5, 0.0, 1.0)
	if splash_fade_start >= 0.0:
		splash.modulate.a = clampf(1.0 - splash_fade_start / 0.7, 0.0, 1.0)
		logo_alpha = 1.0
	else:
		splash.modulate.a = 1.0
	if splash_tex != null:
		splash_tex.modulate.a = logo_alpha
		var mat := splash_tex.material as ShaderMaterial
		if mat != null:
			mat.set_shader_parameter("blur_radius", lerpf(0.06, 0.0, clampf(splash_time / 5.0, 0.0, 1.0)))
	if splash_atom != null:
		splash_atom.queue_redraw()
var http: HTTPRequest

var home_root: Control
var catalog_root: Control
var work_root: Control
var home_status: Label
var catalog_status: Label
var catalog_list: VBoxContainer
var search_edit: LineEdit
var discipline_buttons: Dictionary = {}
var model_buttons: Dictionary = {}
var project_name_edit: LineEdit
var project_list: VBoxContainer
var project_status: Label
var project_dir: String = DEFAULT_PROJECT_DIR
var folder_label: Label
var folder_name_edit: LineEdit
var folder_dialog: FileDialog

var selected_disciplines: Array[String] = ["aero"]
var active_models: Array[String] = []
var selected_model := "gmat_orbit"
var metadata: Dictionary = {}
var model_parameters: Dictionary = {}
var canvas: Control
var toolbox_box: VBoxContainer

func _ready() -> void:
	if not OS.is_debug_build():
		get_window().title = _t("app_title") + " (ISCP)"
	_init_defaults()
	_setup_scene()
	_setup_ui()
	_apply_background("")
	_load_selection()
	http = HTTPRequest.new()
	http.timeout = 600.0
	http.request_completed.connect(_on_request_completed)
	add_child(http)
	_fetch_metadata()

func _init_defaults() -> void:
	model_parameters.clear()
	for model_id in FALLBACK_INPUTS:
		var params := {}
		for key in FALLBACK_INPUTS[model_id]:
			params[key] = FALLBACK_INPUTS[model_id][key].get("default", 0.0)
		model_parameters[model_id] = params

# ============ 国际化与主题 ============
const LANGS := {
	"zh": "中文", "en": "English", "fr": "Français", "de": "Deutsch", "es": "Español", "ja": "日本語", "pt": "Português", "it": "Italiano", "ru": "Русский", "ko": "한국어",
}
var LANG := "zh"
const DISC_NAMES := {
	"aero": {"zh": "航天", "en": "Aerospace", "fr": "Aérospatial", "de": "Raumfahrt", "es": "Aeroespacial", "ja": "宇宙航空", "pt": "Aeroespacial", "it": "Aerospaziale", "ru": "Аэрокосмос", "ko": "우주항공"},
	"climate": {"zh": "气候", "en": "Climate", "fr": "Climat", "de": "Klima", "es": "Clima", "ja": "気候", "pt": "Clima", "it": "Clima", "ru": "Климат", "ko": "기후"},
	"ecosystem": {"zh": "生态", "en": "Ecosystem", "fr": "Écosystème", "de": "Ökosystem", "es": "Ecosistema", "ja": "生態系", "pt": "Ecossistema", "it": "Ecosistema", "ru": "Экосистема", "ko": "생태계"},
	"fluid": {"zh": "流体", "en": "Fluid", "fr": "Fluides", "de": "Fluid", "es": "Fluidos", "ja": "流体", "pt": "Fluidos", "it": "Fluidi", "ru": "Гидромеханика", "ko": "유체"},
	"aero_dyn": {"zh": "空气动力", "en": "Aerodynamics", "fr": "Aérodynamique", "de": "Aerodynamik", "es": "Aerodinámica", "ja": "空気力学", "pt": "Aerodinâmica", "it": "Aerodinamica", "ru": "Аэродинамика", "ko": "공기역학"},
	"circuit": {"zh": "电路", "en": "Circuit", "fr": "Circuit", "de": "Schaltung", "es": "Circuito", "ja": "電気回路", "pt": "Circuito", "it": "Circuiti", "ru": "Электроцепи", "ko": "전기회로"},
	"thermo": {"zh": "热力学", "en": "Thermodynamics", "fr": "Thermodynamique", "de": "Thermodynamik", "es": "Termodinámica", "ja": "熱力学", "pt": "Termodinâmica", "it": "Termodinamica", "ru": "Термодинамика", "ko": "열역학"},
	"prob_stats": {"zh": "概率统计", "en": "Probability & Statistics", "fr": "Probabilités & Statistiques", "de": "Statistik", "es": "Probabilidad y Estadística", "ja": "確率統計", "pt": "Probabilidade e Estatística", "it": "Probabilità e Statistica", "ru": "Вероятность и статистика", "ko": "확률통계"},
	"network": {"zh": "网络科学", "en": "Network Science", "fr": "Science des réseaux", "de": "Netzwerk", "es": "Ciencia de redes", "ja": "ネットワーク科学", "pt": "Ciência de Redes", "it": "Scienza delle Reti", "ru": "Теория сетей", "ko": "네트워크 과학"},
	"operations": {"zh": "运筹学", "en": "Operations Research", "fr": "Recherche opérationnelle", "de": "Operations Research", "es": "Investigación operativa", "ja": "オペレーションズ・リサーチ", "pt": "Pesquisa Operacional", "it": "Ricerca Operativa", "ru": "Исследование операций", "ko": "경영과학"},
	"chemistry": {"zh": "化学", "en": "Chemistry", "fr": "Chimie", "de": "Chemie", "es": "Química", "ja": "化学", "pt": "Química", "it": "Chimica", "ru": "Химия", "ko": "화학"},
	"electromagnetics": {"zh": "电磁学", "en": "Electromagnetics", "fr": "Électromagnétisme", "de": "Elektromagnetik", "es": "Electromagnetismo", "ja": "電磁気学", "pt": "Eletromagnetismo", "it": "Elettromagnetismo", "ru": "Электромагнетизм", "ko": "전자기학"},
	"optics": {"zh": "光学", "en": "Optics", "fr": "Optique", "de": "Optik", "es": "Óptica", "ja": "光学", "pt": "Óptica", "it": "Ottica", "ru": "Оптика", "ko": "광학"},
	"acoustics": {"zh": "声学", "en": "Acoustics", "fr": "Acoustique", "de": "Akustik", "es": "Acústica", "ja": "音響学", "pt": "Acústica", "it": "Acustica", "ru": "Акустика", "ko": "음향학"},
	"structural": {"zh": "结构力学", "en": "Structural Mechanics", "fr": "Mécanique des structures", "de": "Strukturmechanik", "es": "Mecánica estructural", "ja": "構造力学", "pt": "Mecânica Estrutural", "it": "Meccanica Strutturale", "ru": "Строительная механика", "ko": "구조역학"},
	"materials": {"zh": "材料科学", "en": "Materials Science", "fr": "Science des matériaux", "de": "Materialwissenschaft", "es": "Ciencia de materiales", "ja": "材料科学", "pt": "Ciência dos Materiais", "it": "Scienza dei Materiali", "ru": "Материаловедение", "ko": "재료과학"},
	"control": {"zh": "控制理论", "en": "Control Theory", "fr": "Théorie du contrôle", "de": "Regelungstechnik", "es": "Teoría de control", "ja": "制御理論", "pt": "Teoria de Controle", "it": "Teoria del Controllo", "ru": "Теория управления", "ko": "제어이론"},
	"signal": {"zh": "信号处理", "en": "Signal Processing", "fr": "Traitement du signal", "de": "Signalverarbeitung", "es": "Procesamiento de señales", "ja": "信号処理", "pt": "Processamento de Sinais", "it": "Elaborazione dei Segnali", "ru": "Обработка сигналов", "ko": "신호처리"},
	"quantum": {"zh": "量子基础", "en": "Quantum Basics", "fr": "Bases quantiques", "de": "Quantengrundlagen", "es": "Fundamentos cuánticos", "ja": "量子基礎", "pt": "Fundamentos Quânticos", "it": "Basi Quantistiche", "ru": "Основы квантовой механики", "ko": "양자기초"},
	"migration": {"zh": "人口迁移", "en": "Migration", "fr": "Migration", "de": "Migration", "es": "Migración", "ja": "人口移動", "pt": "Migração", "it": "Migrazione", "ru": "Миграция", "ko": "인구이동"},
	"game_theory": {"zh": "博弈论", "en": "Game Theory", "fr": "Théorie des jeux", "de": "Spieltheorie", "es": "Teoría de juegos", "ja": "ゲーム理論", "pt": "Teoria dos Jogos", "it": "Teoria dei Giochi", "ru": "Теория игр", "ko": "게임이론"},
	"economics": {"zh": "经济学", "en": "Economics", "fr": "Économie", "de": "Wirtschaft", "es": "Economía", "ja": "経済学", "pt": "Economia", "it": "Economia", "ru": "Экономика", "ko": "경제학"},
	"sociology": {"zh": "社会学", "en": "Sociology", "fr": "Sociologie", "de": "Soziologie", "es": "Sociología", "ja": "社会学", "pt": "Sociologia", "it": "Sociologia", "ru": "Социология", "ko": "사회학"},
	"transportation": {"zh": "交通科学", "en": "Transportation", "fr": "Transport", "de": "Verkehr", "es": "Transporte", "ja": "交通科学", "pt": "Transporte", "it": "Trasporti", "ru": "Транспорт", "ko": "교통과학"},
	"finance": {"zh": "金融数学", "en": "Financial Mathematics", "fr": "Mathématiques financières", "de": "Finanzmathematik", "es": "Matemáticas financieras", "ja": "金融数学", "pt": "Matemática Financeira", "it": "Matematica Finanziaria", "ru": "Финансовая математика", "ko": "금융수학"},
	"geoscience": {"zh": "地球科学", "en": "Geoscience", "fr": "Géosciences", "de": "Geowissenschaften", "es": "Geociencias", "ja": "地球科学", "pt": "Geociências", "it": "Geoscienze", "ru": "Науки о Земле", "ko": "지구과학"},
	"astronomy": {"zh": "天文学", "en": "Astronomy", "fr": "Astronomie", "de": "Astronomie", "es": "Astronomía", "ja": "天文学", "pt": "Astronomia", "it": "Astronomia", "ru": "Астрономия", "ko": "천문학"},
	"psychology": {"zh": "心理学决策", "en": "Psychology & Decision", "fr": "Psychologie & décision", "de": "Psychologie", "es": "Psicología y decisión", "ja": "心理学と意思決定", "pt": "Psicologia e Decisão", "it": "Psicologia e Decisione", "ru": "Психология решений", "ko": "심리학과 의사결정"},
}

const STRINGS := {
	"app_title": {"zh": "跨学科仿真协同平台", "en": "Interdisciplinary Simulation Platform", "fr": "Plateforme de simulation interdisciplinaire", "de": "Interdisziplinäre Simulationsplattform", "es": "Plataforma de simulación interdisciplinar", "ja": "学際シミュレーションプラットフォーム", "pt": "Plataforma de Simulação Interdisciplinar", "it": "Piattaforma di Simulazione Interdisciplinare", "ru": "Междисциплинарная платформа моделирования", "ko": "학제 간 시뮬레이션 플랫폼"},
	"step1_subtitle": {"zh": "第 1 步：选择要模拟的学科（可多选），下一步进入模型目录。", "en": "Step 1: Choose disciplines to simulate (multi-select).", "fr": "Étape 1 : choisissez les disciplines à simuler.", "de": "Schritt 1: Disziplinen wählen (Mehrfachauswahl).", "es": "Paso 1: elige disciplinas (selección múltiple).", "ja": "ステップ1：シミュレーションする学問分野を選択（複数可）。", "pt": "Passo 1: escolha as disciplinas a simular (seleção múltipla).", "it": "Passo 1: scegli le discipline da simulare (scelta multipla).", "ru": "Шаг 1: выберите дисциплины для моделирования (несколько).", "ko": "1단계: 시뮬레이션할 학문 분야를 선택하세요(복수 선택)."},
	"selected_prefix": {"zh": "已选择：", "en": "Selected: ", "fr": "Sélection : ", "de": "Ausgewählt: ", "es": "Seleccionado: ", "ja": "選択済み：", "pt": "Selecionado: ", "it": "Selezionato: ", "ru": "Выбрано: ", "ko": "선택됨: "},
	"none_selected": {"zh": "（未选择）", "en": "(none)", "fr": "(aucun)", "de": "(keine)", "es": "(ninguno)", "ja": "（未選択）", "pt": "(nenhum)", "it": "(nessuno)", "ru": "(нет)", "ko": "(없음)"},
	"next_step": {"zh": "下一步：模型目录  →", "en": "Next: Model Catalog  →", "fr": "Suivant : catalogue →", "de": "Weiter: Modellkatalog →", "es": "Siguiente: catálogo →", "ja": "次へ：モデルカタログ →", "pt": "Próximo: Catálogo de Modelos →", "it": "Avanti: Catalogo Modelli →", "ru": "Далее: каталог моделей →", "ko": "다음: 모델 카탈로그 →"},
	"search_ph": {"zh": "🔍 输入关键词（如：温度 / 博弈 / 迁移）", "en": "🔍 Search (e.g. temperature / game / migration)", "fr": "🔍 Recherche (température, jeu, migration…)", "de": "🔍 Suche (z. B. Temperatur, Spiel)", "es": "🔍 Buscar (temperatura, juego, migración…)", "ja": "🔍 検索（例：温度 / ゲーム / 移動）", "pt": "🔍 Buscar (temperatura, jogo, migração…)", "it": "🔍 Cerca (temperatura, gioco…)", "ru": "🔍 Поиск (температура, игра…)", "ko": "🔍 검색(온도, 게임, 이동…)"},
	"run_sim": {"zh": "▶ 运行仿真", "en": "▶ Run Simulation", "fr": "▶ Lancer la simulation", "de": "▶ Simulation starten", "es": "▶ Ejecutar simulación", "ja": "▶ シミュレーション実行", "pt": "▶ Executar Simulação", "it": "▶ Avvia Simulazione", "ru": "▶ Запустить моделирование", "ko": "▶ 시뮬레이션 실행"},
	"back_catalog": {"zh": "← 返回目录", "en": "← Back to Catalog", "fr": "← Retour au catalogue", "de": "← Zum Katalog", "es": "← Volver al catálogo", "ja": "← カタログへ戻る", "pt": "← Voltar ao Catálogo", "it": "← Torna al Catalogo", "ru": "← К каталогу", "ko": "← 카탈로그로 돌아가기"},
	"back_home": {"zh": "← 返回首页", "en": "← Back to Home", "fr": "← Accueil", "de": "← Startseite", "es": "← Inicio", "ja": "← ホームへ戻る", "pt": "← Início", "it": "← Home", "ru": "← На главную", "ko": "← 홈으로"},
	"save_project": {"zh": "💾 保存项目", "en": "💾 Save Project", "fr": "💾 Enregistrer", "de": "💾 Speichern", "es": "💾 Guardar proyecto", "ja": "💾 プロジェクト保存", "pt": "💾 Salvar Projeto", "it": "💾 Salva Progetto", "ru": "💾 Сохранить проект", "ko": "💾 프로젝트 저장"},
	"proj_mgmt": {"zh": "—— 项目管理 ——", "en": "—— Project Manager ——", "fr": "—— Projets ——", "de": "—— Projekte ——", "es": "—— Proyectos ——", "ja": "—— プロジェクト管理 ——", "pt": "—— Projetos ——", "it": "—— Progetti ——", "ru": "—— Проекты ——", "ko": "—— 프로젝트 관리 ——"},
	"selected_models": {"zh": "已选模型", "en": "Selected Models", "fr": "Modèles choisis", "de": "Gewählte Modelle", "es": "Modelos elegidos", "ja": "選択モデル", "pt": "Modelos Escolhidos", "it": "Modelli Scelti", "ru": "Выбранные модели", "ko": "선택 모델"},
	"folder_ph": {"zh": "桌面新建文件夹名", "en": "New desktop folder name", "fr": "Nom du dossier", "de": "Neuer Ordnername", "es": "Nombre de carpeta", "ja": "新規フォルダ名", "pt": "Nome da nova pasta", "it": "Nome nuova cartella", "ru": "Имя новой папки", "ko": "새 폴더 이름"},
	"new_folder": {"zh": "📁 新建", "en": "📁 New", "fr": "📁 Créer", "de": "📁 Neu", "es": "📁 Crear", "ja": "📁 新規", "pt": "📁 Criar", "it": "📁 Nuova", "ru": "📁 Создать", "ko": "📁 새로 만들기"},
	"choose_folder": {"zh": "选择文件夹…", "en": "Choose Folder…", "fr": "Choisir un dossier…", "de": "Ordner wählen…", "es": "Elegir carpeta…", "ja": "フォルダ選択…", "pt": "Escolher pasta…", "it": "Scegli cartella…", "ru": "Выбрать папку…", "ko": "폴더 선택…"},
	"project_name_ph": {"zh": "项目名称", "en": "Project name", "fr": "Nom du projet", "de": "Projektname", "es": "Nombre del proyecto", "ja": "プロジェクト名", "pt": "Nome do projeto", "it": "Nome progetto", "ru": "Название проекта", "ko": "프로젝트 이름"},
	"model_flow_title": {"zh": "模型流程与仿真结果", "en": "Model Workflow & Results", "fr": "Flux de modèles & résultats", "de": "Modellablauf & Ergebnisse", "es": "Flujo y resultados", "ja": "モデルフローと結果", "pt": "Fluxo de Modelos e Resultados", "it": "Flusso Modelli e Risultati", "ru": "Поток моделей и результаты", "ko": "모델 흐름과 결과"},
	"result_curves": {"zh": "结果曲线", "en": "Result Curves", "fr": "Courbes de résultat", "de": "Ergebniskurven", "es": "Curvas de resultado", "ja": "結果カーブ", "pt": "Curvas de Resultado", "it": "Curve dei Risultati", "ru": "Кривые результатов", "ko": "결과 곡선"},
	"smart_summary": {"zh": "智能总结", "en": "Smart Summary", "fr": "Résumé intelligent", "de": "Smarte Zusammenfassung", "es": "Resumen inteligente", "ja": "スマート要約", "pt": "Resumo Inteligente", "it": "Riepilogo Intelligente", "ru": "Умное резюме", "ko": "스마트 요약"},
	"param_settings": {"zh": "参数设置", "en": "Parameters", "fr": "Paramètres", "de": "Parameter", "es": "Parámetros", "ja": "パラメータ設定", "pt": "Parâmetros", "it": "Parametri", "ru": "Параметры", "ko": "매개변수 설정"},
	"current_model": {"zh": "当前模型：", "en": "Current model: ", "fr": "Modèle actuel : ", "de": "Aktuelles Modell: ", "es": "Modelo actual: ", "ja": "現在のモデル：", "pt": "Modelo atual: ", "it": "Modello attuale: ", "ru": "Текущая модель: ", "ko": "현재 모델: "},
	"no_model": {"zh": "未选择", "en": "None", "fr": "Aucun", "de": "Keiner", "es": "Ninguno", "ja": "未選択", "pt": "Nenhum", "it": "Nessuno", "ru": "Нет", "ko": "없음"},
	"add_model_tip": {"zh": "返回目录勾选模型", "en": "Go back and check models", "fr": "Retournez cocher des modèles", "de": "Modelle im Katalog wählen", "es": "Vuelve y marca modelos", "ja": "カタログでモデルを選択", "pt": "Volte e marque modelos", "it": "Torna e seleziona modelli", "ru": "Вернитесь и выберите модели", "ko": "카탈로그에서 모델 선택"},
	"x_axis_prefix": {"zh": "横轴：", "en": "X: ", "fr": "Axe X : ", "de": "X-Achse: ", "es": "Eje X: ", "ja": "横軸：", "pt": "Eixo X: ", "it": "Asse X: ", "ru": "Ось X: ", "ko": "X축: "},
	"plot_hint": {"zh": "滚轮缩放 · 拖拽平移 · 双击复位 · 悬停读数", "en": "Wheel zoom · drag pan · double-click reset · hover readout", "fr": "Molette zoom · glisser · double-clic réinitialiser", "de": "Rad zoomt · Ziehen verschiebt · Doppelklick zurücksetzen", "es": "Rueda zoom · arrastrar · doble clic reiniciar", "ja": "ホイール拡大・ドラッグ移動・ダブルクリックでリセット", "pt": "Roda zoom · arrastar · duplo clique reinicia", "it": "Rotella zoom · trascina · doppio clic reset", "ru": "Колесо — масштаб · перетаскивание · двойной клик — сброс", "ko": "휠 확대 · 드래그 이동 · 더블클릭 초기화"},
	"running_status": {"zh": "正在运行仿真适配器…", "en": "Running simulation…", "fr": "Simulation en cours…", "de": "Simulation läuft…", "es": "Ejecutando simulación…", "ja": "シミュレーション実行中…", "pt": "Executando simulação…", "it": "Simulazione in corso…", "ru": "Идёт моделирование…", "ko": "시뮬레이션 실행 중…"},
	"run_fail": {"zh": "运行失败：", "en": "Run failed: ", "fr": "Échec : ", "de": "Fehlgeschlagen: ", "es": "Error: ", "ja": "実行失敗：", "pt": "Falha: ", "it": "Errore: ", "ru": "Ошибка запуска: ", "ko": "실행 실패: "},
	"service_down": {"zh": "服务不可用：", "en": "Service unavailable: ", "fr": "Service indisponible : ", "de": "Dienst nicht erreichbar: ", "es": "Servicio no disponible: ", "ja": "サービス利用不可：", "pt": "Serviço indisponível: ", "it": "Servizio non disponibile: ", "ru": "Сервис недоступен: ", "ko": "서비스 사용 불가: "},
	"lang_label": {"zh": "语言 Language", "en": "Language", "fr": "Langue", "de": "Sprache", "es": "Idioma", "ja": "言語", "pt": "Idioma", "it": "Lingua", "ru": "Язык", "ko": "언어"},
	"theme_dark": {"zh": "🌙 深色", "en": "🌙 Dark", "fr": "🌙 Sombre", "de": "🌙 Dunkel", "es": "🌙 Oscuro", "ja": "🌙 ダーク", "pt": "🌙 Escuro", "it": "🌙 Scuro", "ru": "🌙 Тёмная", "ko": "🌙 다크"},
	"theme_light": {"zh": "☀️ 浅色", "en": "☀️ Light", "fr": "☀️ Clair", "de": "☀️ Hell", "es": "☀️ Claro", "ja": "☀️ ライト", "pt": "☀️ Claro", "it": "☀️ Chiaro", "ru": "☀️ Светлая", "ko": "☀️ 라이트"},
	"cmd_palette": {"zh": "命令面板", "en": "Command Palette", "fr": "Palette de commandes", "de": "Befehlspalette", "es": "Paleta de comandos", "ja": "コマンドパレット", "pt": "Paleta de Comandos", "it": "Palette Comandi", "ru": "Палитра команд", "ko": "명령 팔레트"},
	"undo": {"zh": "⟲", "en": "⟲", "fr": "⟲", "de": "⟲", "es": "⟲", "ja": "⟲"},
	"redo": {"zh": "⟳", "en": "⟳", "fr": "⟳", "de": "⟳", "es": "⟳", "ja": "⟳"},
	"toast_saved": {"zh": "✅ 项目已保存", "en": "✅ Project saved", "fr": "✅ Projet enregistré", "de": "✅ Projekt gespeichert", "es": "✅ Proyecto guardado", "ja": "✅ プロジェクト保存済み", "pt": "✅ Projeto salvo", "it": "✅ Progetto salvato", "ru": "✅ Проект сохранён", "ko": "✅ 프로젝트 저장됨"},
	"toast_lang": {"zh": "🌐 语言已切换", "en": "🌐 Language switched", "fr": "🌐 Langue changée", "de": "🌐 Sprache gewechselt", "es": "🌐 Idioma cambiado", "ja": "🌐 言語を切替", "pt": "🌐 Idioma alterado", "it": "🌐 Lingua cambiata", "ru": "🌐 Язык изменён", "ko": "🌐 언어 변경됨"},
	"toast_theme": {"zh": "🎨 主题已切换", "en": "🎨 Theme switched", "fr": "🎨 Thème changé", "de": "🎨 Thema gewechselt", "es": "🎨 Tema cambiado", "ja": "🎨 テーマ切替", "pt": "🎨 Tema alterado", "it": "🎨 Tema cambiato", "ru": "🎨 Тема изменена", "ko": "🎨 테마 변경됨"},
	"enter_discipline_first": {"zh": "请至少选择一个学科再进入。", "en": "Select at least one discipline first.", "fr": "Choisissez au moins une discipline.", "de": "Bitte zuerst eine Disziplin wählen.", "es": "Elige al menos una disciplina.", "ja": "先に学問分野を1つ以上選択してください。", "pt": "Escolha ao menos uma disciplina.", "it": "Scegli almeno una disciplina.", "ru": "Сначала выберите дисциплину.", "ko": "학문 분야를 하나 이상 선택하세요."},
	"enter_model_first": {"zh": "请至少勾选一个模型再进入。", "en": "Check at least one model first.", "fr": "Cochez au moins un modèle.", "de": "Bitte zuerst ein Modell wählen.", "es": "Marca al menos un modelo.", "ja": "先にモデルを1つ以上選択してください。", "pt": "Marque ao menos um modelo.", "it": "Seleziona almeno un modello.", "ru": "Сначала выберите модель.", "ko": "모델을 하나 이상 선택하세요."},
	"no_run_tip": {"zh": "运行后在此显示结果曲线", "en": "Run to see result curves", "fr": "Lancez pour voir les courbes", "de": "Nach dem Start erscheinen Kurven", "es": "Ejecuta para ver curvas", "ja": "実行後にカーブが表示されます", "pt": "Execute para ver as curvas", "it": "Avvia per vedere le curve", "ru": "Запустите, чтобы увидеть кривые", "ko": "실행하면 곡선이 표시됩니다"},
	"search_result_none": {"zh": "未找到与“%s”相关的模型，试试其他关键词", "en": "No models found for \"%s\"", "fr": "Aucun modèle pour « %s »", "de": "Keine Modelle für \"%s\"", "es": "Sin modelos para \"%s\"", "ja": "「%s」のモデルが見つかりません", "pt": "Nenhum modelo para “%s”", "it": "Nessun modello per “%s”", "ru": "Модели для “%s” не найдены", "ko": "“%s”에 해당하는 모델 없음"},
	"search_result_hit": {"zh": "搜索“%s”：找到 %d 个相关模型（点击即可勾选，未选学科会自动加入）", "en": "\"%s\": %d models found", "fr": "« %s » : %d modèles", "de": "\"%s\": %d Modelle", "es": "\"%s\": %d modelos", "ja": "「%s」：%d 件", "pt": "“%s”: %d modelos", "it": "“%s”: %d modelli", "ru": "“%s”: найдено %d", "ko": "“%s”: %d개"},
	"op_run": {"zh": "运行仿真", "en": "Run simulation", "fr": "Lancer", "de": "Simulation", "es": "Ejecutar", "ja": "実行", "pt": "Executar", "it": "Avvia", "ru": "Запустить", "ko": "실행"},
	"op_save": {"zh": "保存项目", "en": "Save project", "fr": "Enregistrer", "de": "Speichern", "es": "Guardar", "ja": "保存", "pt": "Salvar projeto", "it": "Salva progetto", "ru": "Сохранить", "ko": "프로젝트 저장"},
	"op_lang": {"zh": "切换语言", "en": "Switch language", "fr": "Changer de langue", "de": "Sprache", "es": "Cambiar idioma", "ja": "言語切替", "pt": "Mudar idioma", "it": "Cambia lingua", "ru": "Сменить язык", "ko": "언어 변경"},
	"op_theme": {"zh": "切换主题", "en": "Toggle theme", "fr": "Thème", "de": "Thema", "es": "Tema", "ja": "テーマ切替", "pt": "Tema", "it": "Tema", "ru": "Тема", "ko": "테마"},
	"op_home": {"zh": "返回首页", "en": "Go home", "fr": "Accueil", "de": "Startseite", "es": "Inicio", "ja": "ホーム", "pt": "Início", "it": "Home", "ru": "На главную", "ko": "홈"},
	"op_catalog": {"zh": "进入目录", "en": "Open catalog", "fr": "Catalogue", "de": "Katalog", "es": "Catálogo", "ja": "カタログ", "pt": "Catálogo", "it": "Catalogo", "ru": "Каталог", "ko": "카탈로그"},
	"op_workbench": {"zh": "进入工作台", "en": "Open workbench", "fr": "Atelier", "de": "Arbeitsbereich", "es": "Taller", "ja": "ワークベンチ", "pt": "Oficina", "it": "Banco di lavoro", "ru": "Рабочая область", "ko": "워크벤치"},
	"close": {"zh": "关闭", "en": "Close", "fr": "Fermer", "de": "Schließen", "es": "Cerrar", "ja": "閉じる", "pt": "Fechar", "it": "Chiudi", "ru": "Закрыть", "ko": "닫기"},
	"coupling_btn": {"zh": "🔗 耦合关系", "en": "🔗 Coupling Relations", "fr": "🔗 Relations de couplage", "de": "🔗 Kopplungen", "es": "🔗 Relaciones de acoplamiento", "ja": "🔗 結合関係", "pt": "🔗 Relações de acoplamento", "it": "🔗 Relazioni di accoppiamento", "ru": "🔗 Связи моделей", "ko": "🔗 결합 관계"},
	"coupling_empty": {"zh": "当前模型组合没有耦合关系", "en": "No coupling relations for this combination", "fr": "Aucune relation de couplage pour cette combinaison", "de": "Keine Kopplungen für diese Kombination", "es": "Sin relaciones de acoplamiento para esta combinación", "ja": "この組み合わせに結合関係はありません", "pt": "Sem relações de acoplamento para esta combinação", "it": "Nessuna relazione di accoppiamento per questa combinazione", "ru": "Для этой комбинации связей нет", "ko": "이 조합에 결합 관계가 없습니다"},
	"sweep_cur": {"zh": "当前值", "en": "Current", "fr": "Actuel", "de": "Aktuell", "es": "Actual", "ja": "現在値", "pt": "Atual", "it": "Attuale", "ru": "Текущее", "ko": "현재 값"},
	"sweep_adj": {"zh": "调整量", "en": "Adjustment", "fr": "Ajustement", "de": "Anpassung", "es": "Ajuste", "ja": "調整量", "pt": "Ajuste", "it": "Regolazione", "ru": "Корректировка", "ko": "조정량"},
	"catalog_title": {"zh": "模型目录", "en": "Model Catalog", "fr": "Catalogue de modèles", "de": "Modellkatalog", "es": "Catálogo de modelos", "ja": "モデルカタログ", "pt": "Catálogo de Modelos", "it": "Catalogo Modelli", "ru": "Каталог моделей", "ko": "모델 카탈로그"},
	"catalog_subtitle": {"zh": "第 2 步：勾选要加入仿真的模型（按学科分组），然后进入工作台。", "en": "Step 2: Check the models to simulate (grouped by discipline), then enter the workbench.", "fr": "Étape 2 : cochez les modèles à simuler, puis entrez dans l'atelier.", "de": "Schritt 2: Modelle auswählen (nach Disziplin gruppiert).", "es": "Paso 2: marca los modelos y entra al taller.", "ja": "ステップ2：シミュレーションするモデルを選択し、ワークベンチへ。", "pt": "Passo 2: marque os modelos a simular e entre na oficina.", "it": "Passo 2: seleziona i modelli ed entra nel banco di lavoro.", "ru": "Шаг 2: отметьте модели и войдите в рабочую область.", "ko": "2단계: 시뮬레이션할 모델을 선택하고 워크벤치로 이동하세요."},
	"search_btn": {"zh": "🔍 搜索", "en": "🔍 Search", "fr": "🔍 Rechercher", "de": "🔍 Suchen", "es": "🔍 Buscar", "ja": "🔍 検索", "pt": "🔍 Buscar", "it": "🔍 Cerca", "ru": "🔍 Поиск", "ko": "🔍 검색"},
	"enter_workbench_btn": {"zh": "进入工作台  →", "en": "Enter Workbench  →", "fr": "Entrer dans l'atelier  →", "de": "Zum Arbeitsbereich  →", "es": "Entrar al taller  →", "ja": "ワークベンチへ  →", "pt": "Entrar na Oficina →", "it": "Vai al Banco di Lavoro →", "ru": "В рабочую область →", "ko": "워크벤치로 →"},
	"new_project_name": {"zh": "新项目", "en": "New Project", "fr": "Nouveau projet", "de": "Neues Projekt", "es": "Nuevo proyecto", "ja": "新規プロジェクト", "pt": "Novo Projeto", "it": "Nuovo Progetto", "ru": "Новый проект", "ko": "새 프로젝트"},
	"folder_prefix": {"zh": "项目文件夹：", "en": "Project folder: ", "fr": "Dossier projet : ", "de": "Projektordner: ", "es": "Carpeta del proyecto: ", "ja": "プロジェクトフォルダ：", "pt": "Pasta do projeto: ", "it": "Cartella progetto: ", "ru": "Папка проекта: ", "ko": "프로젝트 폴더: "},
	"folder_using": {"zh": "已使用文件夹：", "en": "Using folder: ", "fr": "Dossier utilisé : ", "de": "Verwendeter Ordner: ", "es": "Usando carpeta: ", "ja": "使用中フォルダ：", "pt": "Usando pasta: ", "it": "Cartella in uso: ", "ru": "Используется папка: ", "ko": "사용 중 폴더: "},
	"folder_switched": {"zh": "已切换文件夹", "en": "Folder switched", "fr": "Dossier changé", "de": "Ordner gewechselt", "es": "Carpeta cambiada", "ja": "フォルダ切替済み", "pt": "Pasta alterada", "it": "Cartella cambiata", "ru": "Папка изменена", "ko": "폴더 변경됨"},
	"save_fail": {"zh": "保存失败：", "en": "Save failed: ", "fr": "Échec d'enregistrement : ", "de": "Speichern fehlgeschlagen: ", "es": "Error al guardar: ", "ja": "保存失敗：", "pt": "Falha ao salvar: ", "it": "Salvataggio non riuscito: ", "ru": "Ошибка сохранения: ", "ko": "저장 실패: "},
	"saved_prefix": {"zh": "已保存：", "en": "Saved: ", "fr": "Enregistré : ", "de": "Gespeichert: ", "es": "Guardado: ", "ja": "保存済み：", "pt": "Salvo: ", "it": "Salvato: ", "ru": "Сохранено: ", "ko": "저장됨: "},
	"load_fail": {"zh": "读取失败", "en": "Load failed", "fr": "Échec de lecture", "de": "Laden fehlgeschlagen", "es": "Error al cargar", "ja": "読み込み失敗", "pt": "Falha ao carregar", "it": "Caricamento non riuscito", "ru": "Ошибка загрузки", "ko": "불러오기 실패"},
	"project_corrupt": {"zh": "项目文件损坏", "en": "Project file corrupted", "fr": "Fichier projet corrompu", "de": "Projektdatei beschädigt", "es": "Archivo de proyecto dañado", "ja": "プロジェクトファイル破損", "pt": "Arquivo de projeto corrompido", "it": "File progetto corrotto", "ru": "Файл проекта повреждён", "ko": "프로젝트 파일 손상"},
	"loaded_prefix": {"zh": "已加载：", "en": "Loaded: ", "fr": "Chargé : ", "de": "Geladen: ", "es": "Cargado: ", "ja": "読み込み済み：", "pt": "Carregado: ", "it": "Caricato: ", "ru": "Загружено: ", "ko": "불러옴: "},
	"deleted_prefix": {"zh": "已删除：", "en": "Deleted: ", "fr": "Supprimé : ", "de": "Gelöscht: ", "es": "Eliminado: ", "ja": "削除済み：", "pt": "Excluído: ", "it": "Eliminato: ", "ru": "Удалено: ", "ko": "삭제됨: "},
	"param_adjusted": {"zh": "参数调整 ", "en": "parameter adjusted ", "fr": "paramètre ajusté ", "de": "Parameter angepasst ", "es": "parámetro ajustado ", "ja": "パラメータ調整 ", "pt": "parâmetro ajustado ", "it": "parametro regolato ", "ru": "корректировка параметра ", "ko": "파라미터 조정 "},
	"mode_mock": {"zh": "模拟数据", "en": "Simulated Data", "fr": "Données simulées", "de": "Simulierte Daten", "es": "Datos simulados", "ja": "模擬データ", "pt": "Dados simulados", "it": "Dati simulati", "ru": "Модельные данные", "ko": "모의 데이터"},
	"mode_solver": {"zh": "求解器结果", "en": "Solver Result", "fr": "Résultat du solveur", "de": "Solver-Ergebnis", "es": "Resultado del solver", "ja": "ソルバー結果", "pt": "Resultado do solver", "it": "Risultato del solutore", "ru": "Результат решателя", "ko": "솔버 결과"},
	"choose_folder_title": {"zh": "选择项目文件夹", "en": "Choose Project Folder", "fr": "Choisir le dossier", "de": "Projektordner wählen", "es": "Elegir carpeta", "ja": "プロジェクトフォルダ選択", "pt": "Escolher pasta", "it": "Scegli cartella", "ru": "Выбор папки проекта", "ko": "프로젝트 폴더 선택"},
	"stats_max_min": {"zh": "最大 %s，最小 %s", "en": "Max %s, Min %s", "fr": "Max %s, Min %s", "de": "Max %s, Min %s", "es": "Máx %s, Mín %s", "ja": "最大 %s、最小 %s", "pt": "Máx %s, Mín %s", "it": "Max %s, Min %s", "ru": "Макс %s, Мин %s", "ko": "최대 %s, 최소 %s"},
	"card_edit_tip": {"zh": "点击编辑参数", "en": "Click to edit parameters", "fr": "Cliquer pour modifier", "de": "Klicken zum Bearbeiten", "es": "Clic para editar", "ja": "クリックでパラメータ編集", "pt": "Clique para editar", "it": "Clic per modificare", "ru": "Нажмите для правки", "ko": "클릭하여 매개변수 편집"},	"add_model_from_left": {"zh": "从左侧工具栏添加模型", "en": "Add models from the left toolbar", "fr": "Ajoutez des modèles depuis la barre de gauche", "de": "Modelle über die linke Leiste hinzufügen", "es": "Añade modelos desde la barra izquierda", "ja": "左ツールバーからモデルを追加", "pt": "Adicione modelos pela barra esquerda", "it": "Aggiungi modelli dalla barra sinistra", "ru": "Добавьте модели из левой панели", "ko": "왼쪽 도구 모음에서 모델 추가"},
	"unit_note": {"zh": "结果单位：位置 m、速度 m/s、密度 kg/m³", "en": "Units: position m, velocity m/s, density kg/m³", "fr": "Unités : position m, vitesse m/s, densité kg/m³", "de": "Einheiten: Position m, Geschwindigkeit m/s, Dichte kg/m³", "es": "Unidades: posición m, velocidad m/s, densidad kg/m³", "ja": "単位：位置 m、速度 m/s、密度 kg/m³", "pt": "Unidades: posição m, velocidade m/s, densidade kg/m³", "it": "Unità: posizione m, velocità m/s, densità kg/m³", "ru": "Единицы: позиция м, скорость м/с, плотность кг/м³", "ko": "단위: 위치 m, 속도 m/s, 밀도 kg/m³"},
	"combo_unsupported": {"zh": "模型组合不支持：航天链路需三件齐全（碎片轨道 + 大气密度 + 大气阻力）；其他模型可单独或任意多个联合（多个时自动进行学科交叉耦合仿真）。", "en": "Unsupported combo: the space chain needs all three (orbit + atmosphere + drag); other models can run alone or jointly (joint runs auto-couple).", "fr": "Combinaison non prise en charge : la chaîne spatiale exige les 3 maillons ; les autres modèles peuvent être couplés.", "de": "Kombination nicht unterstützt: Raumfahrtkette braucht alle 3 Glieder; andere Modelle werden automatisch gekoppelt.", "es": "Combinación no soportada: la cadena espacial necesita los 3 eslabones; los demás se acoplan automáticamente.", "ja": "サポート外の組合せ：宇宙チェーンは3点セット必須。他モデルは自動結合されます。", "pt": "Combinação não suportada: a cadeia espacial exige os 3 elos; demais modelos são acoplados automaticamente.", "it": "Combinazione non supportata: la catena spaziale richiede 3 elementi; gli altri modelli vengono accoppiati automaticamente.", "ru": "Комбинация не поддерживается: космическая цепочка требует 3 звена; остальные модели связываются автоматически.", "ko": "지원되지 않는 조합: 우주 체인은 3가지가 모두 필요하며, 다른 모델은 자동 결합됩니다."},
	"coupling_report": {"zh": "🔗 耦合报告：", "en": "🔗 Coupling report: ", "fr": "🔗 Rapport de couplage : ", "de": "🔗 Kopplungsbericht: ", "es": "🔗 Informe de acoplamiento: ", "ja": "🔗 結合レポート：", "pt": "🔗 Relatório de acoplamento: ", "it": "🔗 Rapporto di accoppiamento: ", "ru": "🔗 Отчёт о связях: ", "ko": "🔗 결합 보고서: "},
	"use_prefix": {"zh": "本模型可用于", "en": "This model can be used for ", "fr": "Ce modèle sert à ", "de": "Dieses Modell dient für ", "es": "Este modelo sirve para ", "ja": "本モデルは次の用途に使えます：", "pt": "Este modelo serve para ", "it": "Questo modello serve per ", "ru": "Модель используется для ", "ko": "이 모델은 다음에 사용 가능: "},
}

func _t(key: String) -> String:
	var m: Dictionary = STRINGS.get(key, {})
	if m.is_empty():
		return key
	var v: String = str(m.get(LANG, ""))
	if v == "":
		v = str(m.get("zh", key))
	return v

func _disc_name(disc_id: String) -> String:
	var m: Dictionary = DISC_NAMES.get(disc_id, {})
	if m.is_empty():
		return disc_id
	var v: String = str(m.get(LANG, ""))
	if v == "":
		v = str(m.get("zh", disc_id))
	return v

func _model_name(mid: String) -> String:
	var m: Dictionary = MODEL_NAMES.get(mid, {})
	if not m.is_empty():
		var v: String = str(m.get(LANG, ""))
		if v != "":
			return v
	return str(MODEL_LABELS.get(mid, mid))
func _localize_conclusion(text: String) -> String:
	if LANG == "zh":
		return text
	if _zh_param.is_empty():
		_parameter_label("__warmup__")
	var out := text
	var items: Array = []
	for zh in _zh_param:
		items.append([str(zh), 0])
	for zh in _zh_model:
		items.append([str(zh), 1])
	for zh in EXTRA_LABELS:
		items.append([str(zh), 2])
	items.sort_custom(func(a, b): return str(a[0]).length() > str(b[0]).length())
	for it in items:
		var zh: String = str(it[0])
		if zh.length() < 2:
			continue
		if int(it[1]) == 0:
			out = out.replace(zh, _parameter_label(_zh_param[zh]))
		elif int(it[1]) == 1:
			out = out.replace(zh, _model_name(_zh_model[zh]))
		else:
			var xd: Dictionary = EXTRA_LABELS.get(zh, {})
			var xv: String = str(xd.get(LANG, ""))
			if xv != "":
				out = out.replace(zh, xv)
	return out
const BACKGROUNDS := {
	"": {"bg": Color(0.008, 0.014, 0.05), "fog": Color(0.02, 0.04, 0.10)},
	"aero": {"bg": Color(0.004, 0.012, 0.06), "fog": Color(0.01, 0.03, 0.12)},
	"climate": {"bg": Color(0.008, 0.05, 0.055), "fog": Color(0.02, 0.09, 0.10)},
	"ecosystem": {"bg": Color(0.02, 0.05, 0.02), "fog": Color(0.04, 0.09, 0.04)},
	"fluid": {"bg": Color(0.005, 0.04, 0.07), "fog": Color(0.01, 0.07, 0.12)},
	"aero_dyn": {"bg": Color(0.04, 0.015, 0.07), "fog": Color(0.07, 0.03, 0.12)},
	"circuit": {"bg": Color(0.055, 0.035, 0.008), "fog": Color(0.10, 0.06, 0.02)},
}

func _setup_scene() -> void:
	var env_node := WorldEnvironment.new()
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.008, 0.014, 0.05)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.16, 0.20, 0.38)
	env.ambient_light_energy = 0.7
	env.fog_enabled = true
	env.fog_density = 0.0012
	env_node.environment = env
	add_child(env_node)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 0, 10.5)
	add_child(camera)
	camera.look_at(Vector3.ZERO)
	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-25, -35, 0)
	light.light_energy = 1.4
	add_child(light)

func _apply_background(disc_id: String) -> void:
	if env == null:
		return
	var info: Dictionary = BACKGROUNDS.get(disc_id, BACKGROUNDS[""])
	env.background_color = info["bg"]
	env.fog_light_color = info["fog"]
	if bg_rect != null:
		bg_rect.texture = MULTI_BG_TEXTURE
		bg_rect.modulate = Color(1.0, 1.0, 1.0, 1.0)
		bg_rect.visible = true

func _discipline_of_model(model_id: String) -> String:
	for d in DISCIPLINES:
		for mid in d["models"]:
			if str(mid) == model_id:
				return str(d["id"])
	return ""

# ============ UI 骨架 ============
func _setup_ui() -> void:
	var th := _build_ui_theme()
	var bg_layer := CanvasLayer.new()
	bg_layer.layer = -1
	add_child(bg_layer)
	bg_rect = TextureRect.new()
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg_rect.visible = false
	bg_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bg_layer.add_child(bg_rect)
	var layer := CanvasLayer.new()
	add_child(layer)
	home_root = Control.new()
	home_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	home_root.theme = th
	layer.add_child(home_root)
	_build_home()
	catalog_root = Control.new()
	catalog_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catalog_root.visible = false
	catalog_root.theme = th
	layer.add_child(catalog_root)
	_build_catalog()
	work_root = Control.new()
	work_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	work_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	work_root.visible = false
	work_root.theme = th
	layer.add_child(work_root)
	_build_workbench()
	_build_splash(layer)
	palette_overlay = Control.new()
	palette_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	palette_overlay.visible = false
	palette_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	layer.add_child(palette_overlay)
	toast_label = Label.new()
	toast_label.anchor_left = 0.5
	toast_label.anchor_right = 0.5
	toast_label.anchor_top = 1.0
	toast_label.anchor_bottom = 1.0
	toast_label.offset_left = -320.0
	toast_label.offset_right = 320.0
	toast_label.offset_top = -96.0
	toast_label.offset_bottom = -54.0
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 24)
	toast_label.add_theme_color_override("font_color", Color(0.9, 1.0, 1.0))
	toast_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	toast_label.add_theme_constant_override("outline_size", 4)
	toast_label.visible = false
	toast_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(toast_label)

func _build_ui_theme() -> Theme:
	var th := Theme.new()
	var dark := true
	var btn_bg: Color = Color(0.09, 0.12, 0.22, 0.92) if dark else Color(0.93, 0.95, 0.98, 0.95)
	var btn_border: Color = Color(0.25, 0.4, 0.6, 0.8) if dark else Color(0.62, 0.68, 0.78, 0.95)
	var btn_hover_bg: Color = Color(0.16, 0.24, 0.4, 0.95) if dark else Color(0.8, 0.87, 0.97, 1.0)
	var btn_hover_border: Color = Color(0.4, 0.7, 1.0, 1.0) if dark else Color(0.2, 0.5, 0.95, 1.0)
	var btn_pressed_bg: Color = Color(0.2, 0.35, 0.55, 1.0) if dark else Color(0.68, 0.78, 0.94, 1.0)
	var font_col: Color = Color(0.92, 0.96, 1.0) if dark else Color(0.12, 0.16, 0.24)
	var normal := StyleBoxFlat.new()
	normal.bg_color = btn_bg
	normal.border_color = btn_border
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	normal.content_margin_left = 14.0
	normal.content_margin_right = 14.0
	normal.content_margin_top = 8.0
	normal.content_margin_bottom = 8.0
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = btn_hover_bg
	hover.border_color = btn_hover_border
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = btn_pressed_bg
	pressed.border_color = btn_hover_border
	th.set_stylebox("normal", "Button", normal)
	th.set_stylebox("hover", "Button", hover)
	th.set_stylebox("pressed", "Button", pressed)
	th.set_stylebox("focus", "Button", hover)
	th.set_color("font_color", "Button", font_col)
	th.set_color("font_hover_color", "Button", Color(0.1, 0.4, 0.9) if not dark else Color.WHITE)
	th.set_color("font_pressed_color", "Button", Color(0.1, 0.4, 0.9) if not dark else Color.WHITE)
	th.set_color("font_focus_color", "Button", Color(0.1, 0.4, 0.9) if not dark else Color.WHITE)
	var le := StyleBoxFlat.new()
	le.bg_color = Color(0.04, 0.06, 0.12, 0.9) if dark else Color(1.0, 1.0, 1.0, 0.95)
	le.border_color = Color(0.25, 0.4, 0.6, 0.9) if dark else Color(0.6, 0.65, 0.75, 0.95)
	le.set_border_width_all(1)
	le.set_corner_radius_all(6)
	le.content_margin_left = 10.0
	le.content_margin_top = 8.0
	le.content_margin_bottom = 8.0
	th.set_stylebox("normal", "LineEdit", le)
	var le_focus := le.duplicate() as StyleBoxFlat
	le_focus.border_color = Color(0.4, 0.75, 1.0, 1.0)
	th.set_stylebox("focus", "LineEdit", le_focus)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.12, 0.18, 0.3, 0.85) if dark else Color(0.86, 0.89, 0.94, 0.9)
	sb.set_corner_radius_all(5)
	th.set_stylebox("scroll", "VScrollBar", sb)
	th.set_stylebox("scroll", "HScrollBar", sb)
	var grab := StyleBoxFlat.new()
	grab.bg_color = Color(0.35, 0.55, 0.85, 0.95) if dark else Color(0.45, 0.55, 0.7, 0.95)
	grab.set_corner_radius_all(5)
	th.set_stylebox("grabber", "VScrollBar", grab)
	th.set_stylebox("grabber", "HScrollBar", grab)
	return th

func _glass_style(alpha: float, border: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	if true:
		style.bg_color = Color(0.008, 0.014, 0.05, alpha)
	else:
		style.bg_color = Color(0.97, 0.98, 1.0, alpha)
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	return style

func _build_splash(layer: CanvasLayer) -> void:
	splash = Control.new()
	splash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash.mouse_filter = Control.MOUSE_FILTER_STOP
	splash.modulate.a = 1.0
	layer.add_child(splash)
	var bg := ColorRect.new()
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.color = Color(0.0, 0.0, 0.0, 1.0)
	splash.add_child(bg)
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	splash.add_child(vp)
	splash_atom = Control.new()
	splash_atom.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash_atom.custom_minimum_size = Vector2(512, 512)
	splash_atom.draw.connect(_draw_atom.bind(splash_atom))
	vp.add_child(splash_atom)
	splash_tex = TextureRect.new()
	splash_tex.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	splash_tex.texture = vp.get_texture()
	splash_tex.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	splash_tex.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	splash_tex.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/splash_blur.gdshader")
	splash_tex.material = mat
	splash.add_child(splash_tex)
	splash_tex.modulate.a = 0.0
	_start_splash_timer()

func _start_splash_timer() -> void:
	await get_tree().create_timer(7.0).timeout
	if splash != null and not splash_done:
		splash_fade_start = 0.0

func _draw_ellipse_glow(ctrl: Control, center: Vector2, rx: float, ry: float, rot_deg: float, color: Color, width: float) -> void:
	var pts := PackedVector2Array()
	var n := 72
	for i in range(n + 1):
		var a := TAU * float(i) / float(n)
		pts.append(center + Vector2(cos(a) * rx, sin(a) * ry).rotated(deg_to_rad(rot_deg)))
	ctrl.draw_polyline(pts, color, width, true)

func _draw_atom(ctrl: Control) -> void:
	var c := Vector2(256.0, 256.0)
	var s := 2.0
	var rx := 86.0 * s
	var ry := 33.0 * s
	var t := splash_time
	for i in range(6):
		ctrl.draw_circle(c, (24.0 + i * 20.0) * s, Color(0.23, 0.51, 0.94, 0.05 - i * 0.006))
	var rots := [0.0, 60.0, 120.0]
	for rot in rots:
		_draw_ellipse_glow(ctrl, c, rx, ry, rot, Color(0.23, 0.51, 0.94, 0.25), 11.0 * s)
	for rot in rots:
		_draw_ellipse_glow(ctrl, c, rx, ry, rot, Color(0.37, 0.65, 0.98, 0.85), 4.5 * s)
	var speeds := [0.9, -0.6, 0.45]
	var phases := [0.0, 2.1, 4.2, 1.0]
	var el := 0
	for rot_idx in range(3):
		var count := 2 if rot_idx == 0 else 1
		for k in range(count):
			var ang: float = float(speeds[rot_idx]) * t + float(phases[el % 4]) + float(k) * PI
			var p := c + Vector2(cos(ang) * rx, sin(ang) * ry).rotated(deg_to_rad(rots[rot_idx]))
			ctrl.draw_circle(p, 11.0 * s, Color(0.23, 0.51, 0.94, 0.3))
			ctrl.draw_circle(p, 6.0 * s, Color(0.75, 0.86, 1.0, 0.95))
			el += 1
	ctrl.draw_circle(c, 30.0 * s, Color(0.23, 0.51, 0.94, 0.25))
	ctrl.draw_arc(c, 20.0 * s, 0.0, TAU, 64, Color(0.15, 0.42, 0.92, 0.95), 3.5 * s, true)
	ctrl.draw_circle(c, 12.5 * s, Color(0.25, 0.55, 0.98, 1.0))

func _panel(parent: Control, width: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.custom_minimum_size.x = width
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.01, 0.02, 0.06, 0.93)
	style.border_color = Color(0.05, 0.85, 1.0, 0.9)
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	p.add_theme_stylebox_override("panel", style)
	parent.add_child(p)
	return p

func _label(parent: Control, text: String, size: int, key: String = "") -> Label:
	var l := Label.new()
	l.text = text
	if key != "":
		_i18n_labels.append([l, key])
	l.add_theme_font_size_override("font_size", size + 2)
	l.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
	l.add_theme_constant_override("outline_size", 3)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(l)
	return l

# ============ 首页：学科选择（全屏布局） ============
func _build_home() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 56.0
	panel.offset_top = 28.0
	panel.offset_right = -56.0
	panel.offset_bottom = -28.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.008, 0.014, 0.05, 0.88)
	style.border_color = Color(0.05, 0.85, 1.0, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", style)
	home_root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 18)
	panel.add_child(v)
	var top_row := HBoxContainer.new()
	top_row.alignment = BoxContainer.ALIGNMENT_END
	v.add_child(top_row)
	lang_select = OptionButton.new()
	lang_select.add_theme_font_size_override("font_size", 24)
	var light_font := FontFile.new()
	if light_font.load_dynamic_font("C:/Windows/Fonts/msyhl.ttc") == OK:
		lang_select.add_theme_font_override("font", light_font)
	for lang_id in LANGS:
		lang_select.add_item(str(LANGS[lang_id]))
		if lang_id == LANG:
			lang_select.select(lang_select.item_count - 1)
	lang_select.custom_minimum_size = Vector2(0, 96)
	lang_select.focus_mode = Control.FOCUS_NONE
	lang_select.get_popup().id_pressed.connect(_on_language_selected)
	top_row.add_child(lang_select)
	home_title = _label(v, _t("app_title"), 52, "app_title")
	home_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_subtitle = _label(v, _t("step1_subtitle"), 26, "step1_subtitle")
	home_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 18)
	scroll.add_child(grid)
	for d in DISCIPLINES:
		var btn := Button.new()
		btn.toggle_mode = true
		btn.custom_minimum_size = Vector2(420, 150)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.add_theme_font_size_override("font_size", 38)
		btn.pressed.connect(_on_discipline_toggled.bind(str(d["id"])))
		btn.set_meta("disc_id", str(d["id"]))
		grid.add_child(btn)
		discipline_buttons[str(d["id"])] = btn
	home_status = _label(v, _t("selected_prefix") + "…", 26)
	home_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	home_enter = Button.new()
	home_enter.text = _t("next_step")
	home_enter.custom_minimum_size.y = 88
	home_enter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	home_enter.add_theme_font_size_override("font_size", 34)
	home_enter.pressed.connect(_enter_catalog)
	v.add_child(home_enter)
	_refresh_discipline_buttons()

func _refresh_discipline_buttons() -> void:
	for d in DISCIPLINES:
		var disc_id: String = str(d["id"])
		var btn: Button = discipline_buttons.get(disc_id)
		if btn == null:
			continue
		var on := disc_id in selected_disciplines
		btn.button_pressed = on
		btn.text = ("✓ " if on else "○ ") + _disc_name(disc_id)
		btn.modulate = Color(0.55, 1.0, 1.0) if on else Color(1.0, 1.0, 1.0)
	var names: Array[String] = []
	for d in DISCIPLINES:
		if str(d["id"]) in selected_disciplines:
			names.append(_disc_name(str(d["id"])))
	home_status.text = _t("selected_prefix") + ("、".join(names) if names.size() > 0 else _t("none_selected"))

func _on_discipline_toggled(disc_id: String) -> void:
	if disc_id in selected_disciplines:
		selected_disciplines.erase(disc_id)
		var to_remove: Array[String] = []
		for d in DISCIPLINES:
			if str(d["id"]) == disc_id:
				for m in d["models"]:
					to_remove.append(str(m))
		for m in to_remove:
			if m in active_models:
				active_models.erase(m)
				model_parameters.erase(m)
				if selected_model == m:
					selected_model = ""
	else:
		selected_disciplines.append(disc_id)
	_refresh_discipline_buttons()
	_update_catalog_buttons()
	_update_catalog_status()
	_save_selection()

func _save_selection() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("disciplines", "selected", selected_disciplines)
	cfg.set_value("settings", "project_dir", project_dir)
	cfg.save(SAVE_PATH)

	if _zh_model.is_empty():
		for mid in MODEL_LABELS:
			_zh_model[str(MODEL_LABELS[mid])] = mid
func _load_selection() -> void:
	LANG = "zh"
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		var saved: Array = cfg.get_value("disciplines", "selected", [])
		if saved.size() > 0:
			selected_disciplines.clear()
			for item in saved:
				selected_disciplines.append(str(item))
		project_dir = str(cfg.get_value("settings", "project_dir", DEFAULT_PROJECT_DIR))
	_refresh_discipline_buttons()

func _fade_in_page(root: Control) -> void:
	root.visible = true
	root.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(root, "modulate:a", 1.0, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)

# ============ 现代化交互：语言/主题/命令面板/Toast/历史/撤销 ============


func _toast(text: String) -> void:
	if toast_label == null:
		return
	toast_label.text = text
	toast_label.visible = true
	toast_label.modulate.a = 1.0
	var tw := create_tween()
	tw.tween_interval(2.2)
	tw.tween_property(toast_label, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func() -> void:
		if toast_label != null:
			toast_label.visible = false)

func _on_language_selected(idx: int) -> void:
	var keys: Array = LANGS.keys()
	if idx >= 0 and idx < keys.size():
		LANG = str(keys[idx])
		_save_selection()
		_apply_language_texts()
		get_window().title = _t("app_title") + " (ISCP)"
		_toast(_t("toast_lang"))

func _apply_language_texts() -> void:
	if is_instance_valid(home_title):
		home_title.text = _t("app_title")
	if is_instance_valid(home_subtitle):
		home_subtitle.text = _t("step1_subtitle")
	if is_instance_valid(home_enter):
		home_enter.text = _t("next_step")
	if is_instance_valid(catalog_title_l):
		catalog_title_l.text = _t("catalog_title")
	if is_instance_valid(catalog_subtitle_l):
		catalog_subtitle_l.text = _t("catalog_subtitle")
	if is_instance_valid(catalog_enter):
		catalog_enter.text = _t("enter_workbench_btn")
	if is_instance_valid(catalog_back):
		catalog_back.text = _t("back_home")
	if is_instance_valid(search_btn_ref):
		search_btn_ref.text = _t("search_btn")
	if is_instance_valid(search_edit):
		search_edit.placeholder_text = _t("search_ph")
	if is_instance_valid(catalog_status):
		catalog_status.text = _t("selected_models") + "：%d" % active_models.size()
	if is_instance_valid(work_title):
		work_title.text = _t("app_title")
	if is_instance_valid(run_button):
		run_button.text = _t("run_sim")
	if is_instance_valid(flow_title):
		flow_title.text = _t("model_flow_title")
	if is_instance_valid(curves_title):
		curves_title.text = _t("result_curves")
	if is_instance_valid(concl_header) and concl_header.visible:
		concl_header.text = _t("smart_summary")
	if is_instance_valid(concl_use) and _last_uses.size() > 0:
		concl_use.text = _t("use_prefix") + "、".join(_last_uses)
	if is_instance_valid(wb_back):
		wb_back.text = _t("back_catalog")
	if is_instance_valid(wb_home):
		wb_home.text = _t("back_home")
	if is_instance_valid(wb_proj_head):
		wb_proj_head.text = _t("proj_mgmt")
	if is_instance_valid(wb_new_folder):
		wb_new_folder.text = _t("new_folder")
	if is_instance_valid(wb_pick):
		wb_pick.text = _t("choose_folder")
	if is_instance_valid(wb_save):
		wb_save.text = _t("save_project")
	if is_instance_valid(cpl_btn):
		cpl_btn.text = _t("coupling_btn")


	if is_instance_valid(folder_name_edit):
		folder_name_edit.placeholder_text = _t("folder_ph")
	if is_instance_valid(project_name_edit):
		project_name_edit.placeholder_text = _t("project_name_ph")
		var cur: String = project_name_edit.text.strip_edges()
		var is_default := false
		for lid in LANGS:
			if cur == str(STRINGS["new_project_name"][lid]):
				is_default = true
		if cur == "" or is_default:
			project_name_edit.text = _t("new_project_name")
	if is_instance_valid(folder_dialog):
		folder_dialog.title = _t("choose_folder_title")
	if is_instance_valid(folder_label):
		_update_folder_label()
	for pair in _i18n_labels:
		var lbl: Label = pair[0]
		if is_instance_valid(lbl):
			lbl.text = _t(str(pair[1]))
	if is_instance_valid(result_label) and result_plot != null and result_plot.has_meta("points"):
		_rebuild_result_lines()
	_refresh_discipline_buttons()
	if catalog_root.visible:
		_refresh_catalog()
	if work_root.visible:
		_rebuild_toolbox()
		if is_instance_valid(seed_label):
			_show_parameters()
		if is_instance_valid(result_plot):
			result_plot.queue_redraw()

func _rebuild_pages() -> void:
	var home_visible := home_root.visible
	var catalog_visible := catalog_root.visible
	var work_visible := work_root.visible
	for child in home_root.get_children().duplicate():
		child.free()
	for child in catalog_root.get_children().duplicate():
		child.free()
	for child in work_root.get_children().duplicate():
		child.free()
	discipline_buttons.clear()
	model_buttons.clear()
	var th := _build_ui_theme()
	home_root.theme = th
	catalog_root.theme = th
	work_root.theme = th
	_build_home()
	_build_catalog()
	_build_workbench()
	home_root.visible = home_visible
	catalog_root.visible = catalog_visible
	work_root.visible = work_visible
	home_root.modulate.a = 1.0
	catalog_root.modulate.a = 1.0
	work_root.modulate.a = 1.0
	_refresh_discipline_buttons()
	if catalog_visible:
		_refresh_catalog()
	if work_visible:
		_rebuild_toolbox()
		_rebuild_canvas()
		_show_parameters()

func _toggle_palette() -> void:
	if palette_overlay == null:
		return
	palette_visible = not palette_visible
	palette_overlay.visible = palette_visible
	if palette_visible:
		_build_palette_items()

func _build_palette_items() -> void:
	for child in palette_overlay.get_children().duplicate():
		child.free()
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(480, 0)
	panel.add_theme_stylebox_override("panel", _glass_style(0.97, Color(0.4, 0.7, 1.0, 0.9)))
	palette_overlay.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 8)
	panel.add_child(v)
	var header := _label(v, _t("cmd_palette"), 30, "cmd_palette")
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var actions: Array = [
		[_t("op_home"), Callable(self, "_goto_home")],
		[_t("op_catalog"), Callable(self, "_enter_catalog")],
		[_t("op_workbench"), Callable(self, "_enter_workbench")],
		[_t("op_run"), Callable(self, "_run_simulation")],
		[_t("op_save"), Callable(self, "_save_project")],
	]
	for a in actions:
		var b := Button.new()
		b.text = str(a[0])
		b.add_theme_font_size_override("font_size", 24)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var fn: Callable = a[1]
		b.pressed.connect(func() -> void:
			palette_overlay.visible = false
			palette_visible = false
			fn.call())
		v.add_child(b)





func _build_label_map() -> Dictionary:
	var label_map := {}
	for k in _zh_param:
		label_map[str(k)] = _parameter_label(_zh_param[k])
	for k in _zh_model:
		label_map[str(k)] = _model_name(_zh_model[k])
	for k in EXTRA_LABELS:
		var xd2: Dictionary = EXTRA_LABELS.get(k, {})
		var xv2: String = str(xd2.get(LANG, ""))
		if xv2 != "":
			label_map[str(k)] = xv2
	for dk in DISC_NAMES:
		var dn: Dictionary = DISC_NAMES.get(dk, {})
		var dv: String = str(dn.get(LANG, ""))
		if dv != "":
			label_map[str(dn.get("zh", ""))] = dv
	return label_map


func _show_couplings() -> void:
	if active_models.is_empty():
		_toast(_t("enter_model_first"))
		return
	palette_visible = true
	palette_overlay.visible = true
	for child in palette_overlay.get_children().duplicate():
		child.free()
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	panel.custom_minimum_size = Vector2(680, 0)
	panel.add_theme_stylebox_override("panel", _glass_style(0.97, Color(0.4, 0.7, 1.0, 0.9)))
	palette_overlay.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	panel.add_child(v)
	var header := _label(v, _t("coupling_btn"), 28, "coupling_btn")
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var status := _label(v, "…", 20)
	var req := HTTPRequest.new()
	add_child(req)
	var payload := {"workflow": active_models, "parameters": model_parameters, "lang": LANG, "label_map": _build_label_map()}
	req.request_completed.connect(func(_r: int, code: int, _h: PackedStringArray, body: PackedByteArray):
		var lines := ""
		if code == 200:
			var parsed = JSON.parse_string(body.get_string_from_utf8())
			if parsed is Dictionary and (parsed.get("links") as Array).size() > 0:
				for link in parsed["links"]:
					var src_name := _model_name(str(link.get("source_model", "")))
					var tgt_name := _model_name(str(link.get("target_model", "")))
					var tgt_param := _parameter_label(str(link.get("target_param", "")))
					var sv: String = str(link.get("source_value", "—"))
					var dl: String = str(link.get("delta", "—"))
					lines += "\n▶ " + str(link.get("name", "")) + "：" + str(link.get("desc", ""))
					lines += "\n    " + src_name + "." + str(link.get("source_output", "")) + "（" + _t("sweep_cur") + " " + sv + "） → " + tgt_name + "." + tgt_param + "（" + _t("sweep_adj") + " " + dl + "）"
			else:
				lines = _t("coupling_empty")
		else:
			lines = _t("coupling_empty")
		status.text = lines
		status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		req.queue_free())
	req.request(SERVICE_URL + "/couplings", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))
	var close_btn := Button.new()
	close_btn.text = _t("close")
	close_btn.add_theme_font_size_override("font_size", 22)
	close_btn.pressed.connect(func() -> void:
		palette_overlay.visible = false
		palette_visible = false)
	v.add_child(close_btn)

func _unhandled_input(event: InputEvent) -> void:
	if splash != null and not splash_done:
		return
	if not (event is InputEventKey):
		return
	var key_event := event as InputEventKey
	if not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_ESCAPE:
		if palette_overlay != null and palette_overlay.visible:
			palette_overlay.visible = false
			palette_visible = false
		elif work_root.visible:
			_enter_catalog()
		elif catalog_root.visible:
			_goto_home()
		get_viewport().set_input_as_handled()
	elif key_event.ctrl_pressed and key_event.keycode == KEY_K:
		_toggle_palette()
		get_viewport().set_input_as_handled()
	elif key_event.ctrl_pressed and key_event.keycode == KEY_R and work_root.visible:
		_run_simulation()
		get_viewport().set_input_as_handled()
	elif key_event.ctrl_pressed and key_event.keycode == KEY_S and work_root.visible:
		_save_project()
		get_viewport().set_input_as_handled()
	elif key_event.ctrl_pressed and key_event.keycode == KEY_Z and work_root.visible:
		_param_undo()
		get_viewport().set_input_as_handled()
	elif key_event.ctrl_pressed and key_event.keycode == KEY_Y and work_root.visible:
		_param_redo()
		get_viewport().set_input_as_handled()

func _param_undo() -> void:
	var hist: Dictionary = param_history.get(selected_model, {})
	var stack: Array = hist.get("stack", [])
	var pos: int = int(hist.get("pos", 0))
	if pos <= 0 or stack.is_empty():
		return
	pos -= 1
	model_parameters[selected_model] = (stack[pos] as Dictionary).duplicate(true)
	param_history[selected_model] = {"stack": stack, "pos": pos}
	_loading_params = true
	_show_parameters()
	_loading_params = false

func _param_redo() -> void:
	var hist: Dictionary = param_history.get(selected_model, {})
	var stack: Array = hist.get("stack", [])
	var pos: int = int(hist.get("pos", 0))
	if stack.is_empty() or pos >= stack.size() - 1:
		return
	pos += 1
	model_parameters[selected_model] = (stack[pos] as Dictionary).duplicate(true)
	param_history[selected_model] = {"stack": stack, "pos": pos}
	_loading_params = true
	_show_parameters()
	_loading_params = false

func _enter_catalog() -> void:
	if selected_disciplines.is_empty():
		home_status.text = _t("enter_discipline_first")
		return
	home_root.visible = false
	work_root.visible = false
	_fade_in_page(catalog_root)
	_apply_background(selected_disciplines[0] if selected_disciplines.size() > 0 else "")
	_refresh_catalog()

func _enter_workbench() -> void:
	if active_models.is_empty():
		catalog_status.text = _t("enter_model_first")
		return
	catalog_root.visible = false
	_fade_in_page(work_root)
	if selected_model == "" or selected_model not in active_models:
		selected_model = active_models[0]
	_apply_background(_discipline_of_model(selected_model))
	_rebuild_toolbox()
	_rebuild_canvas()
	_show_parameters()

# ============ 第二页：模型目录 ============
func _build_catalog() -> void:
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 56.0
	panel.offset_top = 28.0
	panel.offset_right = -56.0
	panel.offset_bottom = -28.0
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.008, 0.014, 0.05, 0.88)
	style.border_color = Color(0.05, 0.85, 1.0, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	panel.add_theme_stylebox_override("panel", style)
	catalog_root.add_child(panel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	panel.add_child(v)
	catalog_title_l = _label(v, _t("catalog_title"), 52, "catalog_title")
	home_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	catalog_subtitle_l = _label(v, _t("catalog_subtitle"), 26, "catalog_subtitle")
	home_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var search_row := HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 8)
	v.add_child(search_row)
	search_edit = LineEdit.new()
	search_edit.placeholder_text = _t("search_ph")
	search_edit.custom_minimum_size.y = 60
	search_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	search_edit.add_theme_font_size_override("font_size", 26)
	search_edit.clear_button_enabled = true
	search_edit.text_submitted.connect(func(_text: String) -> void: _refresh_catalog())
	search_edit.focus_exited.connect(_refresh_catalog)
	search_edit.text_changed.connect(func(new_text: String) -> void:
		if new_text.strip_edges() == "":
			_refresh_catalog())
	search_row.add_child(search_edit)
	search_btn_ref = Button.new()
	search_btn_ref.text = _t("search_btn")
	search_btn_ref.custom_minimum_size.y = 60
	search_btn_ref.add_theme_font_size_override("font_size", 24)
	search_btn_ref.pressed.connect(_refresh_catalog)
	search_row.add_child(search_btn_ref)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	catalog_list = VBoxContainer.new()
	catalog_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog_list.add_theme_constant_override("separation", 16)
	scroll.add_child(catalog_list)
	catalog_status = _label(v, _t("selected_models") + "：0", 26)
	catalog_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	catalog_back = Button.new()
	catalog_back.text = _t("back_home")
	catalog_back.custom_minimum_size.y = 76
	catalog_back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog_back.add_theme_font_size_override("font_size", 30)
	catalog_back.pressed.connect(_goto_home)
	row.add_child(catalog_back)
	catalog_enter = Button.new()
	catalog_enter.text = _t("enter_workbench_btn")
	catalog_enter.custom_minimum_size.y = 76
	catalog_enter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog_enter.add_theme_font_size_override("font_size", 30)
	catalog_enter.pressed.connect(_enter_workbench)
	row.add_child(catalog_enter)

func _refresh_catalog() -> void:
	for child in catalog_list.get_children():
		child.free()
	model_buttons.clear()
	var query: String = search_edit.text.strip_edges().to_lower() if search_edit != null else ""
	if query != "":
		var matched: Array[Dictionary] = []
		for d in DISCIPLINES:
			for model_id in d["models"]:
				var mid: String = str(model_id)
				var hay: String = (str(_model_name(mid)) + " " + str(MODEL_DESCS.get(mid, "")) + " " + mid + " " + _disc_name(str(d["id"]))).to_lower()
				if query in hay:
					matched.append({"disc": _disc_name(str(d["id"])), "disc_id": str(d["id"]), "model": mid})
		var info := Label.new()
		info.text = (_t("search_result_hit") % [search_edit.text, matched.size()]) if matched.size() > 0 else (_t("search_result_none") % search_edit.text)
		info.add_theme_font_size_override("font_size", 26)
		info.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.85))
		info.add_theme_constant_override("outline_size", 3)
		catalog_list.add_child(info)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 10)
		catalog_list.add_child(list)
		for item in matched:
			var mid: String = str(item["model"])
			var btn := Button.new()
			btn.toggle_mode = true
			btn.custom_minimum_size = Vector2(0, 92)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.add_theme_font_size_override("font_size", 28)
			btn.pressed.connect(_on_model_toggled.bind(mid))
			list.add_child(btn)
			model_buttons[mid] = btn
		_update_catalog_buttons()
		_update_catalog_status()
		return
	for d in DISCIPLINES:
		var disc_id: String = str(d["id"])
		if disc_id not in selected_disciplines:
			continue
		var section := VBoxContainer.new()
		section.add_theme_constant_override("separation", 8)
		catalog_list.add_child(section)
		var head := Label.new()
		head.text = "—— " + _disc_name(str(d["id"])) + " ——"
		head.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
		head.add_theme_font_size_override("font_size", 32)
		section.add_child(head)
		var list := VBoxContainer.new()
		list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		list.add_theme_constant_override("separation", 10)
		section.add_child(list)
		for model_id in d["models"]:
			var mid: String = str(model_id)
			var btn := Button.new()
			btn.toggle_mode = true
			btn.custom_minimum_size = Vector2(0, 92)
			btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			btn.add_theme_font_size_override("font_size", 28)
			btn.pressed.connect(_on_model_toggled.bind(mid))
			list.add_child(btn)
			model_buttons[mid] = btn
	_update_catalog_buttons()
	_update_catalog_status()

func _update_catalog_buttons() -> void:
	for model_id in model_buttons:
		var btn: Button = model_buttons[model_id]
		var on: bool = model_id in active_models
		btn.button_pressed = on
		btn.text = ("✓ " if on else "○ ") + str(_model_name(model_id)) + ("  ——  " + str(MODEL_DESCS.get(model_id, "")) if LANG == "zh" else "")
		btn.modulate = Color(0.55, 1.0, 1.0) if on else Color(1.0, 1.0, 1.0)

func _update_catalog_status() -> void:
	catalog_status.text = _t("selected_models") + "：%d" % active_models.size()

func _on_model_toggled(model_id: String) -> void:
	if model_id in active_models:
		active_models.erase(model_id)
		model_parameters.erase(model_id)
		if selected_model == model_id:
			selected_model = ""
	else:
		active_models.append(model_id)
		var fresh := {}
		var inputs: Dictionary = FALLBACK_INPUTS.get(model_id, {})
		for key in inputs:
			fresh[key] = inputs[key].get("default", 0.0)
		model_parameters[model_id] = fresh
		var disc_id := _discipline_of_model(model_id)
		if disc_id != "" and disc_id not in selected_disciplines:
			selected_disciplines.append(disc_id)
			_save_selection()
			_refresh_discipline_buttons()
	_update_catalog_buttons()
	_update_catalog_status()

# ============ 工作台 ============
func _build_workbench() -> void:
	var root := HBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.add_theme_constant_override("separation", 8)
	work_root.add_child(root)
	var toolbox := _panel(root, 350)
	var tb_scroll := ScrollContainer.new()
	tb_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tb_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbox.add_child(tb_scroll)
	toolbox_box = VBoxContainer.new()
	toolbox_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	toolbox_box.add_theme_constant_override("separation", 10)
	tb_scroll.add_child(toolbox_box)
	_label(toolbox_box, _t("selected_models"), 34, "selected_models")
	wb_back = Button.new()
	wb_back.text = _t("back_catalog")
	wb_back.add_theme_font_size_override("font_size", 25)
	wb_back.pressed.connect(_enter_catalog)
	toolbox_box.add_child(wb_back)
	wb_home = Button.new()
	wb_home.text = _t("back_home")
	wb_home.add_theme_font_size_override("font_size", 25)
	wb_home.pressed.connect(_goto_home)
	toolbox_box.add_child(wb_home)
	# ---- 项目管理 ----
	var proj_sec := VBoxContainer.new()
	proj_sec.name = "ProjectSection"
	proj_sec.add_theme_constant_override("separation", 8)
	toolbox_box.add_child(proj_sec)
	wb_proj_head = Label.new()
	wb_proj_head.text = _t("proj_mgmt")
	wb_proj_head.add_theme_color_override("font_color", Color(0.95, 0.85, 0.4))
	wb_proj_head.add_theme_font_size_override("font_size", 22)
	proj_sec.add_child(wb_proj_head)
	folder_label = Label.new()
	folder_label.add_theme_font_size_override("font_size", 17)
	folder_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	proj_sec.add_child(folder_label)
	var folder_row := HBoxContainer.new()
	folder_row.add_theme_constant_override("separation", 4)
	proj_sec.add_child(folder_row)
	folder_name_edit = LineEdit.new()
	folder_name_edit.placeholder_text = _t("folder_ph")
	folder_name_edit.add_theme_font_size_override("font_size", 19)
	folder_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	folder_row.add_child(folder_name_edit)
	wb_new_folder = Button.new()
	wb_new_folder.text = _t("new_folder")
	wb_new_folder.add_theme_font_size_override("font_size", 19)
	wb_new_folder.pressed.connect(_new_project_folder)
	folder_row.add_child(wb_new_folder)
	wb_pick = Button.new()
	wb_pick.text = _t("choose_folder")
	wb_pick.add_theme_font_size_override("font_size", 19)
	wb_pick.pressed.connect(_open_folder_dialog)
	proj_sec.add_child(wb_pick)
	project_name_edit = LineEdit.new()
	project_name_edit.placeholder_text = _t("project_name_ph")
	project_name_edit.text = _t("new_project_name")
	project_name_edit.add_theme_font_size_override("font_size", 21)
	proj_sec.add_child(project_name_edit)
	wb_save = Button.new()
	wb_save.text = _t("save_project")
	wb_save.add_theme_font_size_override("font_size", 23)
	wb_save.pressed.connect(_save_project)
	proj_sec.add_child(wb_save)
	project_status = Label.new()
	project_status.add_theme_font_size_override("font_size", 18)
	project_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	proj_sec.add_child(project_status)
	project_list = VBoxContainer.new()
	project_list.add_theme_constant_override("separation", 4)
	proj_sec.add_child(project_list)
	folder_dialog = FileDialog.new()
	folder_dialog.access = FileDialog.ACCESS_FILESYSTEM
	folder_dialog.file_mode = FileDialog.FILE_MODE_OPEN_DIR
	folder_dialog.title = _t("choose_folder_title")
	folder_dialog.dir_selected.connect(_on_folder_selected)
	add_child(folder_dialog)
	_update_folder_label()
	_refresh_project_list()
	var workspace := VBoxContainer.new()
	workspace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	workspace.add_theme_constant_override("separation", 12)
	root.add_child(workspace)
	work_title = _label(workspace, _t("app_title"), 40, "app_title")
	work_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var run_row := HBoxContainer.new()
	workspace.add_child(run_row)
	run_button = Button.new()
	run_button.text = _t("run_sim")
	run_button.custom_minimum_size.y = 68
	run_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run_button.add_theme_font_size_override("font_size", 30)
	run_button.pressed.connect(_run_simulation)
	run_row.add_child(run_button)
	var tool2 := HBoxContainer.new()
	tool2.add_theme_constant_override("separation", 10)
	workspace.add_child(tool2)
	cpl_btn = Button.new()
	cpl_btn.text = _t("coupling_btn")
	cpl_btn.add_theme_font_size_override("font_size", 22)
	cpl_btn.pressed.connect(_show_couplings)
	tool2.add_child(cpl_btn)

	canvas = PanelContainer.new()
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var canvas_style := StyleBoxFlat.new()
	canvas_style.bg_color = Color(0.01, 0.02, 0.06, 0.45)
	canvas_style.border_color = Color(0.05, 0.85, 1.0, 0.7)
	canvas_style.set_border_width_all(1)
	canvas_style.set_corner_radius_all(8)
	canvas.add_theme_stylebox_override("panel", canvas_style)
	workspace.add_child(canvas)
	var right := _panel(root, 450)
	var r_scroll := ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_child(r_scroll)
	var rv := VBoxContainer.new()
	rv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rv.name = "ParameterPanel"
	rv.add_theme_constant_override("separation", 12)
	r_scroll.add_child(rv)
	_label(rv, _t("param_settings"), 34, "param_settings")
	seed_label = Label.new()
	seed_label.add_theme_font_size_override("font_size", 25)
	rv.add_child(seed_label)
	var undo_row := HBoxContainer.new()
	undo_row.add_theme_constant_override("separation", 8)
	rv.add_child(undo_row)
	var undo_btn := Button.new()
	undo_btn.text = _t("undo")
	undo_btn.add_theme_font_size_override("font_size", 18)
	undo_btn.tooltip_text = "Ctrl+Z"
	undo_btn.pressed.connect(_param_undo)
	undo_row.add_child(undo_btn)
	var redo_btn := Button.new()
	redo_btn.text = _t("redo")
	redo_btn.add_theme_font_size_override("font_size", 18)
	redo_btn.tooltip_text = "Ctrl+Y"
	redo_btn.pressed.connect(_param_redo)
	undo_row.add_child(redo_btn)
	param_box = VBoxContainer.new()
	param_box.name = "ParamBox"
	param_box.add_theme_constant_override("separation", 10)
	rv.add_child(param_box)

func _goto_home() -> void:
	work_root.visible = false
	catalog_root.visible = false
	_fade_in_page(home_root)
	_apply_background("")
	_refresh_discipline_buttons()

func _rebuild_toolbox() -> void:
	for child in toolbox_box.get_children():
		if child.name == "ToolSection":
			child.free()
	var section := VBoxContainer.new()
	section.name = "ToolSection"
	section.add_theme_constant_override("separation", 8)
	toolbox_box.add_child(section)
	var head := Label.new()
	head.text = _t("selected_models") + " (%d)" % active_models.size()
	head.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
	head.add_theme_font_size_override("font_size", 26)
	section.add_child(head)
	if active_models.is_empty():
		var tip := Label.new()
		tip.text = _t("add_model_tip")
		tip.add_theme_font_size_override("font_size", 22)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		section.add_child(tip)
	for model_id in active_models:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		section.add_child(row)
		var name_label := Label.new()
		name_label.text = "● " + str(_model_name(model_id))
		name_label.add_theme_font_size_override("font_size", 27)
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		row.add_child(name_label)
		var remove := Button.new()
		remove.text = "✕"
		remove.add_theme_font_size_override("font_size", 25)
		remove.pressed.connect(_remove_model.bind(model_id))
		row.add_child(remove)

func _remove_model(model_id: String) -> void:
	active_models.erase(model_id)
	model_parameters.erase(model_id)
	if selected_model == model_id:
		if active_models.size() > 0:
			selected_model = active_models[0]
		else:
			selected_model = ""
	_rebuild_toolbox()
	_rebuild_canvas()
	_show_parameters()
	_update_catalog_buttons()
	_update_catalog_status()

func _add_model(model_id: String) -> void:
	if model_id not in active_models:
		active_models.append(model_id)
	if selected_model == "":
		selected_model = model_id
	_rebuild_canvas()
	_show_parameters()

# ============ 项目管理 ============
func _update_folder_label() -> void:
	if folder_label == null:
		return
	folder_label.text = _t("folder_prefix") + "\n" + project_dir

func _new_project_folder() -> void:
	var name := folder_name_edit.text.strip_edges()
	if name == "":
		name = "SimProjects"
	var path := "C:/Users/zhang/Desktop/" + name
	DirAccess.make_dir_recursive_absolute(path)
	project_dir = path
	_save_selection()
	_update_folder_label()
	_refresh_project_list()
	project_status.text = _t("folder_using") + name

func _open_folder_dialog() -> void:
	if folder_dialog != null:
		folder_dialog.popup_centered_ratio(0.7)

func _on_folder_selected(path: String) -> void:
	project_dir = path
	_save_selection()
	_update_folder_label()
	_refresh_project_list()
	project_status.text = _t("folder_switched")

func _save_project() -> void:
	var name := project_name_edit.text.strip_edges()
	if name == "":
		name = _t("new_project_name")
	DirAccess.make_dir_recursive_absolute(project_dir)
	var data := {
		"disciplines": selected_disciplines,
		"models": active_models,
		"parameters": model_parameters,
		"saved_at": Time.get_datetime_string_from_system(),
	}
	var f := FileAccess.open(project_dir + "/" + name + ".json", FileAccess.WRITE)
	if f == null:
		project_status.text = _t("save_fail") + str(FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data))
	f.close()
	project_status.text = _t("saved_prefix") + name
	_refresh_project_list()
	_toast(_t("toast_saved"))

func _refresh_project_list() -> void:
	if project_list == null:
		return
	for child in project_list.get_children():
		child.queue_free()
	var dir := DirAccess.open(project_dir)
	if dir == null:
		return
	var files := dir.get_files()
	for fname in files:
		if not fname.ends_with(".json"):
			continue
		var base := fname.trim_suffix(".json")
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		project_list.add_child(row)
		var load_btn := Button.new()
		load_btn.text = "📂 " + base
		load_btn.add_theme_font_size_override("font_size", 20)
		load_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		load_btn.pressed.connect(_load_project.bind(base))
		row.add_child(load_btn)
		var del_btn := Button.new()
		del_btn.text = "🗑"
		del_btn.add_theme_font_size_override("font_size", 20)
		del_btn.pressed.connect(_delete_project.bind(base))
		row.add_child(del_btn)

func _load_project(base: String) -> void:
	var f := FileAccess.open(project_dir + "/" + base + ".json", FileAccess.READ)
	if f == null:
		project_status.text = _t("load_fail")
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not parsed is Dictionary:
		project_status.text = _t("project_corrupt")
		return
	var disc: Array = parsed.get("disciplines", [])
	selected_disciplines.clear()
	for item in disc:
		selected_disciplines.append(str(item))
	_save_selection()
	var mods: Array = parsed.get("models", [])
	active_models.clear()
	for item in mods:
		active_models.append(str(item))
	var params: Dictionary = parsed.get("parameters", {})
	for mid in params:
		if model_parameters.has(str(mid)):
			for pkey in params[mid]:
				model_parameters[str(mid)][str(pkey)] = params[mid][pkey]
	selected_model = active_models[0] if active_models.size() > 0 else ""
	project_status.text = _t("loaded_prefix") + base
	_refresh_discipline_buttons()
	_refresh_catalog()
	catalog_root.visible = false
	home_root.visible = false
	work_root.visible = true
	_apply_background(_discipline_of_model(selected_model))
	_rebuild_toolbox()
	_rebuild_canvas()
	_show_parameters()
	_refresh_project_list()

func _delete_project(base: String) -> void:
	DirAccess.remove_absolute(project_dir + "/" + base + ".json")
	project_status.text = _t("deleted_prefix") + base
	_refresh_project_list()

func _select_model(model_id: String) -> void:
	selected_model = model_id
	_apply_background(_discipline_of_model(model_id))
	_show_parameters()

func _rebuild_canvas() -> void:
	if canvas == null:
		return
	for child in canvas.get_children():
		child.free()
	var c_scroll := ScrollContainer.new()
	c_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.add_child(c_scroll)
	var v := VBoxContainer.new()
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_theme_constant_override("separation", 14)
	c_scroll.add_child(v)
	flow_title = _label(v, _t("model_flow_title"), 34, "model_flow_title")
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 10)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	if active_models.is_empty():
		var tip_row := HBoxContainer.new()
		tip_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tip_row.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(tip_row)
		var tip_lbl := _label(tip_row, _t("add_model_from_left"), 20, "add_model_from_left")
		tip_lbl.autowrap_mode = TextServer.AUTOWRAP_OFF
	else:
		for i in range(active_models.size()):
			var model_id: String = active_models[i]
			var card := Button.new()
			card.custom_minimum_size = Vector2(240, 140)
			card.add_theme_font_size_override("font_size", 26)
			card.text = "● " + str(_model_name(model_id)) + "\n\n" + _t("card_edit_tip")
			card.pressed.connect(_select_model.bind(model_id))
			row.add_child(card)
			if i < active_models.size() - 1:
				_label(row, "→", 28)
	result_label = _label(v, "", 22)
	curves_title = _label(v, _t("result_curves"), 28, "result_curves")
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 12)
	v.add_child(inner)
	result_plot = Control.new()
	result_plot.custom_minimum_size = Vector2(650, 440)
	result_plot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_plot.mouse_filter = Control.MOUSE_FILTER_STOP
	result_plot.draw.connect(_draw_curves.bind(result_plot))
	result_plot.gui_input.connect(_on_plot_input)
	inner.add_child(result_plot)
	concl_header = _label(inner, _t("smart_summary"), 28, "smart_summary")
	concl_explain = _label(inner, "", 22)
	concl_use = _label(inner, "", 22)
	concl_header.visible = false
	concl_explain.visible = false
	concl_use.visible = false

# ============ 参数面板 ============
func _unit_symbol(u: String) -> String:
	var out := u.strip_edges()
	var zh_map := {
		"无量纲": "", "公里": "km", "度": "°", "天": "d", "月": "mo", "年": "yr",
		"米": "m", "秒": "s", "只": "ind.", "人": "people", "级": "levels",
		"株": "plants", "种": "spp.", "千焦": "kJ", "欧姆": "Ω", "法拉": "F",
		"伏特": "V", "亨利": "H", "赫兹": "Hz", "安培": "A", "开尔文": "K",
		"摄氏度": "°C", "毫米": "mm", "帕斯卡": "Pa", "瓦特": "W", "千克": "kg",
		"平方米": "m²", "平方公里": "km²", "平方米/千克": "m²/kg", "公里/秒": "km/s",
		"1/天": "1/d", "1/月": "1/mo", "1/年": "1/yr", "1/度": "1/°",
		"GtC/年": "GtC/yr", "万元": "10k CNY", "亿元": "100M CNY",
		"万人": "10k people", "万辆": "10k veh", "万人/年": "10k/yr",
		"吨": "t", "吨/公顷·年": "t/(ha·yr)", "公顷": "ha", "分钟": "min",
		"小时": "h", "辆": "veh", "辆/h": "veh/h", "次": "times", "次/日": "/d",
		"件": "pcs", "跳": "hops", "倍": "×", "条": "items", "个": "units",
		"元": "CNY", "步": "steps", "千帕": "kPa", "千牛": "kN", "兆帕": "MPa",
		"千米": "km", "千克/立方米": "kg/m³", "米/秒": "m/s",
		"安培·米": "A·m", "伏特/米": "V/m", "特斯拉": "T", "韦伯": "Wb",
		"西门子": "S", "焦耳": "J", "牛顿": "N", "开尔文/秒": "K/s",
	}
	var found := true
	while found:
		found = false
		for k in zh_map:
			if out.contains(k):
				out = out.replace(k, zh_map[k])
				found = true
	return out
func _show_parameters() -> void:
	if param_box == null:
		return
	_loading_params = true
	for child in param_box.get_children().duplicate():
		child.free()
	if selected_model == "":
		seed_label.text = _t("current_model") + _t("no_model")
		_loading_params = false
		return
	seed_label.text = _t("current_model") + str(_model_name(selected_model))
	var inputs: Dictionary = {}
	if metadata.has(selected_model):
		inputs = metadata[selected_model].get("inputs", {})
	if inputs.is_empty():
		inputs = FALLBACK_INPUTS.get(selected_model, {})
	for key in inputs:
		var spec: Dictionary = inputs[key]
		if not model_parameters[selected_model].has(key):
			model_parameters[selected_model][key] = spec.get("default", 0.0)
		var box := VBoxContainer.new()
		box.name = "DynamicParameter"
		param_box.add_child(box)
		var _us: String = _unit_symbol(str(spec.get("unit", "")))
		_label(box, str(_parameter_label(key)) + ("  (" + _us + ")" if _us != "" else ""), 24)
		var default_value = spec.get("default", 0.0)
		if default_value is String:
			var edit := LineEdit.new()
			edit.add_theme_font_size_override("font_size", 26)
			edit.text = str(model_parameters[selected_model][key])
			edit.text_submitted.connect(func(value: String): model_parameters[selected_model][key] = value)
			edit.focus_exited.connect(func(): model_parameters[selected_model][key] = edit.text)
			box.add_child(edit)
		else:
			var edit := SpinBox.new()
			edit.add_theme_font_size_override("font_size", 26)
			edit.min_value = float(spec.get("min", 0.0))
			edit.max_value = float(spec.get("max", 1000000.0))
			edit.step = 0.1
			edit.value = float(model_parameters[selected_model][key])
			edit.value_changed.connect(_set_parameter.bind(selected_model, key))
			box.add_child(edit)
	if selected_model == "gmat_orbit":
		var d := Label.new()
		d.text = _t("unit_note")
		d.add_theme_font_size_override("font_size", 22)
		param_box.add_child(d)
	_loading_params = false

const PARAM_NAMES := {
	"density_ratio_max": {"en": "Density Ratio Max", "fr": "Rapport densité max", "de": "Dichteverhältnis max", "es": "Relación densidad máx.", "ja": "密度比上限", "pt": "Razão densidade máx.", "it": "Rapporto densità max", "ru": "Макс. отношение плотностей", "ko": "밀도비 상한"},
	"inner_period_days": {"en": "Inner Period", "fr": "Période interne", "de": "Innere Periode", "es": "Período interno", "ja": "内惑星周期", "pt": "Período interno", "it": "Periodo interno", "ru": "Внутренний период", "ko": "내행성 주기"},
	"outer_min_days": {"en": "Outer Min", "fr": "Externe min", "de": "Äußere min", "es": "Exterior mín.", "ja": "外惑星周期下限", "pt": "Exterior mín.", "it": "Esterno min", "ru": "Мин. внешний", "ko": "외행성 주기 하한"},
	"outer_max_days": {"en": "Outer Max", "fr": "Externe max", "de": "Äußere max", "es": "Exterior máx.", "ja": "外惑星周期上限", "pt": "Exterior máx.", "it": "Esterno max", "ru": "Макс. внешний", "ko": "외행성 주기 상한"},
	"luminosity_min": {"en": "Luminosity Min", "fr": "Luminosité min", "de": "Leuchtkraft min", "es": "Luminosidad mín.", "ja": "光度下限", "pt": "Luminosidade mín.", "it": "Luminosità min", "ru": "Мин. светимость", "ko": "광도 하한"},
	"luminosity_max": {"en": "Luminosity Max", "fr": "Luminosité max", "de": "Leuchtkraft max", "es": "Luminosidad máx.", "ja": "光度上限", "pt": "Luminosidade máx.", "it": "Luminosità max", "ru": "Макс. светимость", "ko": "광도 상한"},
	"planet_mass_min": {"en": "Planet Mass Min", "fr": "Masse planète min", "de": "Planetenmasse min", "es": "Masa planeta mín.", "ja": "惑星質量下限", "pt": "Massa planeta mín.", "it": "Massa pianeta min", "ru": "Мин. масса планеты", "ko": "행성 질량 하한"},
	"planet_mass_max": {"en": "Planet Mass Max", "fr": "Masse planète max", "de": "Planetenmasse max", "es": "Masa planeta máx.", "ja": "惑星質量上限", "pt": "Massa planeta máx.", "it": "Massa pianeta max", "ru": "Макс. масса планеты", "ko": "행성 질량 상한"},
	"star_mass": {"en": "Star Mass", "fr": "Masse stellaire", "de": "Sternmasse", "es": "Masa estelar", "ja": "恒星質量", "pt": "Massa estelar", "it": "Massa stellare", "ru": "Масса звезды", "ko": "항성 질량"},
	"orbital_period_days": {"en": "Orbital Period", "fr": "Période orbitale", "de": "Umlaufzeit", "es": "Período orbital", "ja": "公転周期", "pt": "Período orbital", "it": "Periodo orbitale", "ru": "Орбитальный период", "ko": "공전 주기"},
	"peak_luminosity": {"en": "Peak Luminosity", "fr": "Luminosité maximale", "de": "Spitzenleuchtkraft", "es": "Luminosidad máxima", "ja": "ピーク光度", "pt": "Luminosidade de pico", "it": "Luminosità di picco", "ru": "Пиковая светимость", "ko": "최대 광도"},
	"decay_rate": {"en": "Decay Rate", "fr": "Taux de décroissance", "de": "Abklingrate", "es": "Tasa de decaimiento", "ja": "減衰率", "pt": "Taxa de decaimento", "it": "Tasso di decadimento", "ru": "Скорость затухания", "ko": "감쇠율"},
	"loss_aversion": {"en": "Loss Aversion", "fr": "Aversion à la perte", "de": "Verlustaversion", "es": "Aversión a la pérdida", "ja": "損失回避係数", "pt": "Aversão à perda", "it": "Avversione alla perdita", "ru": "Неприятие потерь", "ko": "손실 회피 계수"},
	"outcome_min": {"en": "Outcome Min", "fr": "Résultat min", "de": "Ergebnis min", "es": "Resultado mín.", "ja": "結果下限", "pt": "Resultado mín.", "it": "Risultato min", "ru": "Мин. результат", "ko": "결과 하한"},
	"outcome_max": {"en": "Outcome Max", "fr": "Résultat max", "de": "Ergebnis max", "es": "Resultado máx.", "ja": "結果上限", "pt": "Resultado máx.", "it": "Risultato max", "ru": "Макс. результат", "ko": "결과 상한"},
	"weight_gamma": {"en": "Weight γ", "fr": "Poids γ", "de": "Gewicht γ", "es": "Peso γ", "ja": "加重パラメータγ", "pt": "Peso γ", "it": "Peso γ", "ru": "Вес γ", "ko": "가중 파라미터 γ"},
	"lambda_min": {"en": "λ Min", "fr": "λ min", "de": "λ min", "es": "λ mín.", "ja": "λ下限", "pt": "λ mín.", "it": "λ min", "ru": "Мин. λ", "ko": "λ 하한"},
	"lambda_max": {"en": "λ Max", "fr": "λ max", "de": "λ max", "es": "λ máx.", "ja": "λ上限", "pt": "λ máx.", "it": "λ max", "ru": "Макс. λ", "ko": "λ 상한"},
	"gain_amount": {"en": "Gain Amount", "fr": "Montant du gain", "de": "Gewinnbetrag", "es": "Monto de ganancia", "ja": "利得額", "pt": "Montante do ganho", "it": "Importo del guadagno", "ru": "Размер выигрыша", "ko": "이익 금액"},
	"discount_rate": {"en": "Discount Rate", "fr": "Taux d'escompte", "de": "Abzinsungssatz", "es": "Tasa de descuento", "ja": "割引率", "pt": "Taxa de desconto", "it": "Tasso di sconto", "ru": "Ставка дисконтирования", "ko": "할인율"},
	"delay_max_days": {"en": "Delay Max", "fr": "Délai max", "de": "Verzögerung max", "es": "Retraso máx.", "ja": "最大遅延", "pt": "Atraso máx.", "it": "Ritardo max", "ru": "Макс. задержка", "ko": "최대 지연"},
	"stimulus_min": {"en": "Stimulus Min", "fr": "Stimulus min", "de": "Reiz min", "es": "Estímulo mín.", "ja": "刺激下限", "pt": "Estímulo mín.", "it": "Stimolo min", "ru": "Мин. стимул", "ko": "자극 하한"},
	"stimulus_max": {"en": "Stimulus Max", "fr": "Stimulus max", "de": "Reiz max", "es": "Estímulo máx.", "ja": "刺激上限", "pt": "Estímulo máx.", "it": "Stimolo max", "ru": "Макс. стимул", "ko": "자극 상한"},
	"memory_strength": {"en": "Memory Strength", "fr": "Force de mémoire", "de": "Gedächtnisstärke", "es": "Fuerza de memoria", "ja": "記憶強度", "pt": "Força da memória", "it": "Forza della memoria", "ru": "Прочность памяти", "ko": "기억 강도"},
	"learning_rate": {"en": "Learning Rate", "fr": "Taux d'apprentissage", "de": "Lernrate", "es": "Tasa de aprendizaje", "ja": "学習率", "pt": "Taxa de aprendizagem", "it": "Tasso di apprendimento", "ru": "Скорость обучения", "ko": "학습률"},
	"asymptote": {"en": "Asymptote", "fr": "Asymptote", "de": "Asymptote", "es": "Asíntota", "ja": "漸近線", "pt": "Assíntota", "it": "Asintoto", "ru": "Асимптота", "ko": "점근선"},
	"d_prime": {"en": "d'", "fr": "d'", "de": "d'", "es": "d'", "ja": "弁別力d'", "pt": "d'", "it": "d'", "ru": "d'", "ko": "변별력 d'"},
	"anchor_min": {"en": "Anchor Min", "fr": "Ancre min", "de": "Anker min", "es": "Ancla mín.", "ja": "アンカー下限", "pt": "Âncora mín.", "it": "Ancora min", "ru": "Мин. якорь", "ko": "기준점 하한"},
	"anchor_max": {"en": "Anchor Max", "fr": "Ancre max", "de": "Anker max", "es": "Ancla máx.", "ja": "アンカー上限", "pt": "Âncora máx.", "it": "Ancora max", "ru": "Макс. якорь", "ko": "기준점 상한"},
	"true_value": {"en": "True Value", "fr": "Valeur réelle", "de": "Wahrer Wert", "es": "Valor real", "ja": "真値", "pt": "Valor real", "it": "Valore reale", "ru": "Истинное значение", "ko": "실제 값"},
	"anchor_weight": {"en": "Anchor Weight", "fr": "Poids d'ancrage", "de": "Ankergewicht", "es": "Peso del ancla", "ja": "アンカー重み", "pt": "Peso da âncora", "it": "Peso dell'ancora", "ru": "Вес якоря", "ko": "기준점 가중치"},
	"load_max": {"en": "Load Max", "fr": "Charge max", "de": "Belastung max", "es": "Carga máx.", "ja": "最大負荷", "pt": "Carga máx.", "it": "Carico max", "ru": "Макс. нагрузка", "ko": "최대 부하"},
	"actual_min": {"en": "Actual Min", "fr": "Réel min", "de": "Tatsächlich min", "es": "Real mín.", "ja": "実際リスク下限", "pt": "Real mín.", "it": "Reale min", "ru": "Мин. фактический", "ko": "실제 위험 하한"},
	"actual_max": {"en": "Actual Max", "fr": "Réel max", "de": "Tatsächlich max", "es": "Real máx.", "ja": "実際リスク上限", "pt": "Real máx.", "it": "Reale max", "ru": "Макс. фактический", "ko": "실제 위험 상한"},
	"gain_frame_share": {"en": "Gain Frame Share", "fr": "Part cadre gain", "de": "Gewinnrahmen-Anteil", "es": "Proporción marco ganancia", "ja": "利得フレーム選択率", "pt": "Participação ganho", "it": "Quota frame guadagno", "ru": "Доля выигрышного фрейма", "ko": "이익 프레임 선택률"},
	"loss_frame_share": {"en": "Loss Frame Share", "fr": "Part cadre perte", "de": "Verlustrahmen-Anteil", "es": "Proporción marco pérdida", "ja": "損失フレーム選択率", "pt": "Participação perda", "it": "Quota frame perdita", "ru": "Доля убыточного фрейма", "ko": "손실 프레임 선택률"},
	"interference_max": {"en": "Interference Max", "fr": "Interférence max", "de": "Interferenz max", "es": "Interferencia máx.", "ja": "最大干渉", "pt": "Interferência máx.", "it": "Interferenza max", "ru": "Макс. интерференция", "ko": "최대 간섭"},
	"base_reaction_time": {"en": "Base Reaction Time", "fr": "Temps de réaction de base", "de": "Basisreaktionszeit", "es": "Tiempo reacción base", "ja": "基礎反応時間", "pt": "Tempo reação base", "it": "Tempo di reazione base", "ru": "Базовое время реакции", "ko": "기초 반응 시간"},
	"list_max": {"en": "List Max", "fr": "Liste max", "de": "Liste max", "es": "Lista máx.", "ja": "最大リスト長", "pt": "Lista máx.", "it": "Lista max", "ru": "Макс. список", "ko": "최대 목록 길이"},
	"transmission_rate": {"en": "Transmission Rate", "fr": "Taux de transmission", "de": "Übertragungsrate", "es": "Tasa de transmisión", "ja": "伝染率", "pt": "Taxa de transmissão", "it": "Tasso di trasmissione", "ru": "Скорость передачи", "ko": "전염률"},
	"initial_positive": {"en": "Initial Positive", "fr": "Positif initial", "de": "Anfang positiv", "es": "Positivo inicial", "ja": "初期ポジティブ比率", "pt": "Positivo inicial", "it": "Positivo iniziale", "ru": "Начальная позитивность", "ko": "초기 긍정 비율"},
	"yield_max": {"en": "Yield Max", "fr": "Rendement max", "de": "Rendite max", "es": "Rendimiento máx.", "ja": "利回り上限", "pt": "Rendimento máx.", "it": "Rendimento max", "ru": "Макс. доходность", "ko": "수익률 상한"},
	"current_yield": {"en": "Current Yield", "fr": "Rendement actuel", "de": "Laufende Rendite", "es": "Rendimiento actual", "ja": "現在利回り", "pt": "Rendimento atual", "it": "Rendimento corrente", "ru": "Текущая доходность", "ko": "현재 수익률"},
	"yield_change_max": {"en": "Yield Change Max", "fr": "Variation de rendement max", "de": "Renditeänderung max", "es": "Cambio rendimiento máx.", "ja": "最大利回り変動", "pt": "Variação rendimento máx.", "it": "Variazione rendimento max", "ru": "Макс. изменение доходности", "ko": "최대 수익률 변동"},
	"payment": {"en": "Payment", "fr": "Paiement", "de": "Zahlung", "es": "Pago", "ja": "年支払額", "pt": "Pagamento", "it": "Pagamento", "ru": "Платёж", "ko": "연 지급액"},
	"portfolio_value": {"en": "Portfolio Value", "fr": "Valeur du portefeuille", "de": "Portfoliowert", "es": "Valor de cartera", "ja": "ポートフォリオ価値", "pt": "Valor do portfólio", "it": "Valore di portafoglio", "ru": "Стоимость портфеля", "ko": "포트폴리오 가치"},
	"confidence_min": {"en": "Confidence Min", "fr": "Confiance min", "de": "Konfidenz min", "es": "Confianza mín.", "ja": "信頼度下限", "pt": "Confiança mín.", "it": "Confidenza min", "ru": "Мин. доверие", "ko": "신뢰도 하한"},
	"confidence_max": {"en": "Confidence Max", "fr": "Confiance max", "de": "Konfidenz max", "es": "Confianza máx.", "ja": "信頼度上限", "pt": "Confiança máx.", "it": "Confidenza max", "ru": "Макс. доверие", "ko": "신뢰도 상한"},
	"drift": {"en": "Drift", "fr": "Dérive", "de": "Drift", "es": "Deriva", "ja": "ドリフト率", "pt": "Deriva", "it": "Deriva", "ru": "Дрейф", "ko": "드리프트"},
	"notional": {"en": "Notional", "fr": "Notionnel", "de": "Nominalbetrag", "es": "Nocional", "ja": "想定元本", "pt": "Nocional", "it": "Nozionale", "ru": "Номинал", "ko": "명목 원금"},
	"fixed_rate": {"en": "Fixed Rate", "fr": "Taux fixe", "de": "Fester Zins", "es": "Tasa fija", "ja": "固定金利", "pt": "Taxa fixa", "it": "Tasso fisso", "ru": "Фиксированная ставка", "ko": "고정 금리"},
	"float_min": {"en": "Float Min", "fr": "Flottant min", "de": "Variabel min", "es": "Flotante mín.", "ja": "変動金利下限", "pt": "Flutuante mín.", "it": "Variabile min", "ru": "Мин. плавающая", "ko": "변동금리 하한"},
	"float_max": {"en": "Float Max", "fr": "Flottant max", "de": "Variabel max", "es": "Flotante máx.", "ja": "変動金利上限", "pt": "Flutuante máx.", "it": "Variabile max", "ru": "Макс. плавающая", "ko": "변동금리 상한"},
	"dividend": {"en": "Dividend", "fr": "Dividende", "de": "Dividende", "es": "Dividendo", "ja": "配当", "pt": "Dividendo", "it": "Dividendo", "ru": "Дивиденд", "ko": "배당금"},
	"required_return": {"en": "Required Return", "fr": "Rendement requis", "de": "Geforderte Rendite", "es": "Retorno requerido", "ja": "要求リターン", "pt": "Retorno exigido", "it": "Rendimento richiesto", "ru": "Требуемая доходность", "ko": "요구 수익률"},
	"growth_min": {"en": "Growth Min", "fr": "Croissance min", "de": "Wachstum min", "es": "Crecimiento mín.", "ja": "成長率下限", "pt": "Crescimento mín.", "it": "Crescita min", "ru": "Мин. рост", "ko": "성장률 하한"},
	"growth_max": {"en": "Growth Max", "fr": "Croissance max", "de": "Wachstum max", "es": "Crecimiento máx.", "ja": "成長率上限", "pt": "Crescimento máx.", "it": "Crescita max", "ru": "Макс. рост", "ko": "성장률 상한"},
	"default_prob_min": {"en": "Default Prob Min", "fr": "Défaut min", "de": "Ausfall min", "es": "Incumplimiento mín.", "ja": "デフォルト確率下限", "pt": "Inadimplência mín.", "it": "Default min", "ru": "Мин. дефолт", "ko": "부도 확률 하한"},
	"default_prob_max": {"en": "Default Prob Max", "fr": "Défaut max", "de": "Ausfall max", "es": "Incumplimiento máx.", "ja": "デフォルト確率上限", "pt": "Inadimplência máx.", "it": "Default max", "ru": "Макс. дефолт", "ko": "부도 확률 상한"},
	"a_value": {"en": "a Value", "fr": "Valeur a", "de": "a-Wert", "es": "Valor a", "ja": "a値", "pt": "Valor a", "it": "Valore a", "ru": "Значение a", "ko": "a 값"},
	"b_value": {"en": "b Value", "fr": "Valeur b", "de": "b-Wert", "es": "Valor b", "ja": "b値", "pt": "Valor b", "it": "Valore b", "ru": "Значение b", "ko": "b 값"},
	"magnitude_min": {"en": "Magnitude Min", "fr": "Magnitude min", "de": "Magnitude min", "es": "Magnitud mín.", "ja": "マグニチュード下限", "pt": "Magnitude mín.", "it": "Magnitudo min", "ru": "Мин. магнитуда", "ko": "규모 하한"},
	"magnitude_max": {"en": "Magnitude Max", "fr": "Magnitude max", "de": "Magnitude max", "es": "Magnitud máx.", "ja": "マグニチュード上限", "pt": "Magnitude máx.", "it": "Magnitudo max", "ru": "Макс. магнитуда", "ko": "규모 상한"},
	"age_max_myr": {"en": "Age Max", "fr": "Âge max", "de": "Alter max", "es": "Edad máx.", "ja": "最大海洋地殻年齢", "pt": "Idade máx.", "it": "Età max", "ru": "Макс. возраст", "ko": "최대 해양지각 연령"},
	"depth_max_km": {"en": "Depth Max", "fr": "Profondeur max", "de": "Tiefe max", "es": "Profundidad máx.", "ja": "最大深度", "pt": "Profundidade máx.", "it": "Profondità max", "ru": "Макс. глубина", "ko": "최대 깊이"},
	"pumping_rate": {"en": "Pumping Rate", "fr": "Débit de pompage", "de": "Pumprate", "es": "Tasa de bombeo", "ja": "揚水速度", "pt": "Taxa de bombeamento", "it": "Portata di pompaggio", "ru": "Скорость откачки", "ko": "양수 속도"},
	"transmissivity": {"en": "Transmissivity", "fr": "Transmissivité", "de": "Transmissivität", "es": "Transmisividad", "ja": "透水量係数", "pt": "Transmissividade", "it": "Trasmissività", "ru": "Проводимость", "ko": "투수량 계수"},
	"rainfall_factor": {"en": "Rainfall Factor", "fr": "Facteur pluie", "de": "Regenfaktor", "es": "Factor de lluvia", "ja": "降雨因子", "pt": "Fator de chuva", "it": "Fattore pioggia", "ru": "Фактор осадков", "ko": "강우 인자"},
	"erodibility": {"en": "Erodibility", "fr": "Érodibilité", "de": "Erodierbarkeit", "es": "Erosionabilidad", "ja": "侵食性因子", "pt": "Erodibilidade", "it": "Erodibilità", "ru": "Эродируемость", "ko": "침식성 인자"},
	"slope_factor_min": {"en": "Slope Factor Min", "fr": "Facteur pente min", "de": "Hangfaktor min", "es": "Factor pendiente mín.", "ja": "傾斜因子下限", "pt": "Fator declive mín.", "it": "Fattore pendenza min", "ru": "Мин. фактор уклона", "ko": "경사 인자 하한"},
	"slope_factor_max": {"en": "Slope Factor Max", "fr": "Facteur pente max", "de": "Hangfaktor max", "es": "Factor pendiente máx.", "ja": "傾斜因子上限", "pt": "Fator declive máx.", "it": "Fattore pendenza max", "ru": "Макс. фактор уклона", "ko": "경사 인자 상한"},
	"cover_factor": {"en": "Cover Factor", "fr": "Facteur de couvert", "de": "Bedeckungsfaktor", "es": "Factor de cobertura", "ja": "植被因子", "pt": "Fator de cobertura", "it": "Fattore di copertura", "ru": "Фактор покрова", "ko": "식생 피복 인자"},
	"lapse_rate": {"en": "Lapse Rate", "fr": "Gradient thermique", "de": "Temperaturgradient", "es": "Gradiente térmico", "ja": "気温減率", "pt": "Gradiente térmico", "it": "Gradiente termico", "ru": "Температурный градиент", "ko": "기온 감률"},
	"runoff_coefficient": {"en": "Runoff Coeff.", "fr": "Coefficient de ruissellement", "de": "Abflusskoeffizient", "es": "Coef. de escorrentía", "ja": "流出係数", "pt": "Coef. de escoamento", "it": "Coeff. di deflusso", "ru": "Коэфф. стока", "ko": "유출 계수"},
	"rainfall_intensity": {"en": "Rainfall Intensity", "fr": "Intensité de pluie", "de": "Regenintensität", "es": "Intensidad de lluvia", "ja": "降雨強度", "pt": "Intensidade da chuva", "it": "Intensità di pioggia", "ru": "Интенсивность осадков", "ko": "강우 강도"},
	"equilibrium_altitude_m": {"en": "Equilibrium Altitude", "fr": "Altitude d'équilibre", "de": "Gleichgewichtshöhe", "es": "Altitud de equilibrio", "ja": "平衡線高度", "pt": "Altitude de equilíbrio", "it": "Altitudine di equilibrio", "ru": "Высота равновесия", "ko": "평형선 고도"},
	"balance_gradient": {"en": "Balance Gradient", "fr": "Gradient de bilan", "de": "Bilanzgradient", "es": "Gradiente de balance", "ja": "平衡勾配", "pt": "Gradiente de balanço", "it": "Gradiente di bilancio", "ru": "Градиент баланса", "ko": "평형 구배"},
	"altitude_min_m": {"en": "Altitude Min", "fr": "Altitude min", "de": "Höhe min", "es": "Altitud mín.", "ja": "標高下限", "pt": "Altitude mín.", "it": "Altitudine min", "ru": "Мин. высота", "ko": "고도 하한"},
	"altitude_max_m": {"en": "Altitude Max", "fr": "Altitude max", "de": "Höhe max", "es": "Altitud máx.", "ja": "標高上限", "pt": "Altitude máx.", "it": "Altitudine max", "ru": "Макс. высота", "ko": "고도 상한"},
	"total_rebound_m": {"en": "Total Rebound", "fr": "Rebond total", "de": "Gesamtrückprall", "es": "Rebote total", "ja": "総回復量", "pt": "Rebote total", "it": "Rimbalzo totale", "ru": "Общий подъём", "ko": "총 융기량"},
	"relaxation_time_yr": {"en": "Relaxation Time", "fr": "Temps de relaxation", "de": "Relaxationszeit", "es": "Tiempo de relajación", "ja": "緩和時間", "pt": "Tempo de relaxação", "it": "Tempo di rilassamento", "ru": "Время релаксации", "ko": "이완 시간"},
	"rainfall_min_mm": {"en": "Rainfall Min", "fr": "Pluie min", "de": "Regen min", "es": "Lluvia mín.", "ja": "降雨量下限", "pt": "Chuva mín.", "it": "Pioggia min", "ru": "Мин. осадки", "ko": "강우량 하한"},
	"rainfall_max_mm": {"en": "Rainfall Max", "fr": "Pluie max", "de": "Regen max", "es": "Lluvia máx.", "ja": "降雨量上限", "pt": "Chuva máx.", "it": "Pioggia max", "ru": "Макс. осадки", "ko": "강우량 상한"},
	"infiltration_coefficient": {"en": "Infiltration Coeff.", "fr": "Coefficient d'infiltration", "de": "Infiltrationskoeffizient", "es": "Coef. de infiltración", "ja": "浸透係数", "pt": "Coef. de infiltração", "it": "Coeff. di infiltrazione", "ru": "Коэфф. инфильтрации", "ko": "침투 계수"},
	"thickness_min_m": {"en": "Thickness Min", "fr": "Épaisseur min", "de": "Dicke min", "es": "Espesor mín.", "ja": "厚さ下限", "pt": "Espessura mín.", "it": "Spessore min", "ru": "Мин. толщина", "ko": "두께 하한"},
	"central_mass": {"en": "Central Mass", "fr": "Masse centrale", "de": "Zentralmasse", "es": "Masa central", "ja": "中心天体質量", "pt": "Massa central", "it": "Massa centrale", "ru": "Центральная масса", "ko": "중심 천체 질량"},
	"radius_min_au": {"en": "Radius Min", "fr": "Rayon min", "de": "Radius min", "es": "Radio mín.", "ja": "半径下限", "pt": "Raio mín.", "it": "Raggio min", "ru": "Мин. радиус", "ko": "반지름 하한"},
	"radius_max_au": {"en": "Radius Max", "fr": "Rayon max", "de": "Radius max", "es": "Radio máx.", "ja": "半径上限", "pt": "Raio máx.", "it": "Raggio max", "ru": "Макс. радиус", "ko": "반지름 상한"},
	"semi_major_au": {"en": "Semi-Major Axis", "fr": "Demi-grand axe", "de": "Große Halbachse", "es": "Semieje mayor", "ja": "軌道長半径", "pt": "Semieixo maior", "it": "Semiasse maggiore", "ru": "Большая полуось", "ko": "장반경"},
	"absolute_magnitude": {"en": "Absolute Magnitude", "fr": "Magnitude absolue", "de": "Absolute Helligkeit", "es": "Magnitud absoluta", "ja": "絶対等級", "pt": "Magnitude absoluta", "it": "Magnitudine assoluta", "ru": "Абсолютная величина", "ko": "절대 등급"},
	"distance_min_pc": {"en": "Distance Min", "fr": "Distance min", "de": "Abstand min", "es": "Distancia mín.", "ja": "距離下限", "pt": "Distância mín.", "it": "Distanza min", "ru": "Мин. расстояние", "ko": "거리 하한"},
	"distance_max_pc": {"en": "Distance Max", "fr": "Distance max", "de": "Abstand max", "es": "Distancia máx.", "ja": "距離上限", "pt": "Distância máx.", "it": "Distanza max", "ru": "Макс. расстояние", "ko": "거리 상한"},
	"parallax_min": {"en": "Parallax Min", "fr": "Parallaxe min", "de": "Parallaxe min", "es": "Paralaje mín.", "ja": "視差下限", "pt": "Paralaxe mín.", "it": "Parallasse min", "ru": "Мин. параллакс", "ko": "시차 하한"},
	"parallax_max": {"en": "Parallax Max", "fr": "Parallaxe max", "de": "Parallaxe max", "es": "Paralaje máx.", "ja": "視差上限", "pt": "Paralaxe máx.", "it": "Parallasse max", "ru": "Макс. параллакс", "ko": "시차 상한"},
	"mass_min_solar": {"en": "Mass Min", "fr": "Masse min", "de": "Masse min", "es": "Masa mín.", "ja": "質量下限", "pt": "Massa mín.", "it": "Massa min", "ru": "Мин. масса", "ko": "질량 하한"},
	"mass_max_solar": {"en": "Mass Max", "fr": "Masse max", "de": "Masse max", "es": "Masa máx.", "ja": "質量上限", "pt": "Massa máx.", "it": "Massa max", "ru": "Макс. масса", "ko": "질량 상한"},
	"hubble_constant": {"en": "Hubble Constant", "fr": "Constante de Hubble", "de": "Hubble-Konstante", "es": "Constante de Hubble", "ja": "ハッブル定数", "pt": "Constante de Hubble", "it": "Costante di Hubble", "ru": "Постоянная Хаббла", "ko": "허블 상수"},
	"distance_max_mpc": {"en": "Distance Max", "fr": "Distance max", "de": "Abstand max", "es": "Distancia máx.", "ja": "最大距離", "pt": "Distância máx.", "it": "Distanza max", "ru": "Макс. расстояние", "ko": "최대 거리"},
	"years_gyr": {"en": "Age", "fr": "Âge", "de": "Alter", "es": "Edad", "ja": "宇宙年齢", "pt": "Idade", "it": "Età", "ru": "Возраст", "ko": "우주 나이"},
	"planet_radius_km": {"en": "Planet Radius", "fr": "Rayon planétaire", "de": "Planetenradius", "es": "Radio planetario", "ja": "惑星半径", "pt": "Raio planetário", "it": "Raggio planetario", "ru": "Радиус планеты", "ko": "행성 반지름"},
	"density_ratio_min": {"en": "Density Ratio Min", "fr": "Rapport densité min", "de": "Dichteverhältnis min", "es": "Relación densidad mín.", "ja": "密度比下限", "pt": "Razão densidade mín.", "it": "Rapporto densità min", "ru": "Мин. отношение плотностей", "ko": "밀도비 하한"},
	"group_max": {"en": "Group Max", "fr": "Groupe max", "de": "Gruppe max", "es": "Grupo máx.", "ja": "最大集団", "pt": "Grupo máx.", "it": "Gruppo max", "ru": "Макс. группа", "ko": "최대 집단"},
	"conformity_max": {"en": "Conformity Max", "fr": "Conformité max", "de": "Konformität max", "es": "Conformidad máx.", "ja": "最大同調率", "pt": "Conformidade máx.", "it": "Conformità max", "ru": "Макс. конформизм", "ko": "최대 동조율"},
	"tolerance": {"en": "Tolerance", "fr": "Tolérance", "de": "Toleranz", "es": "Tolerancia", "ja": "許容度", "pt": "Tolerância", "it": "Tolleranza", "ru": "Терпимость", "ko": "관용도"},
	"exponent": {"en": "Exponent", "fr": "Exposant", "de": "Exponent", "es": "Exponente", "ja": "指数", "pt": "Expoente", "it": "Esponente", "ru": "Показатель", "ko": "지수"},
	"group_min": {"en": "Group Min", "fr": "Groupe min", "de": "Gruppe min", "es": "Grupo mín.", "ja": "集団下限", "pt": "Grupo mín.", "it": "Gruppo min", "ru": "Мин. группа", "ko": "집단 하한"},
	"participation_cost": {"en": "Participation Cost", "fr": "Coût de participation", "de": "Teilnahmekosten", "es": "Coste de participación", "ja": "参加コスト", "pt": "Custo de participação", "it": "Costo di partecipazione", "ru": "Издержки участия", "ko": "참여 비용"},
	"spread_rate": {"en": "Spread Rate", "fr": "Taux de propagation", "de": "Ausbreitungsrate", "es": "Tasa de propagación", "ja": "伝播率", "pt": "Taxa de propagação", "it": "Tasso di diffusione", "ru": "Скорость распространения", "ko": "전파율"},
	"initial_aware": {"en": "Initial Aware", "fr": "Connaisseurs initiaux", "de": "Anfangswissende", "es": "Conscientes iniciales", "ja": "初期認知割合", "pt": "Conscientes iniciais", "it": "Consapevoli iniziali", "ru": "Начальная осведомлённость", "ko": "초기 인지 비율"},
	"mobility_rate": {"en": "Mobility Rate", "fr": "Taux de mobilité", "de": "Mobilitätsrate", "es": "Tasa de movilidad", "ja": "流動率", "pt": "Taxa de mobilidade", "it": "Tasso di mobilità", "ru": "Скорость мобильности", "ko": "유동률"},
	"generations": {"en": "Generations", "fr": "Générations", "de": "Generationen", "es": "Generaciones", "ja": "世代数", "pt": "Gerações", "it": "Generazioni", "ru": "Поколения", "ko": "세대 수"},
	"severity_min": {"en": "Severity Min", "fr": "Sévérité min", "de": "Strenge min", "es": "Severidad mín.", "ja": "厳罰度下限", "pt": "Severidade mín.", "it": "Severità min", "ru": "Мин. строгость", "ko": "엄격도 하한"},
	"severity_max": {"en": "Severity Max", "fr": "Sévérité max", "de": "Strenge max", "es": "Severidad máx.", "ja": "厳罰度上限", "pt": "Severidade máx.", "it": "Severità max", "ru": "Макс. строгость", "ko": "엄격도 상한"},
	"base_crime_rate": {"en": "Base Crime Rate", "fr": "Taux de crime de base", "de": "Basis-Kriminalitätsrate", "es": "Tasa criminal base", "ja": "基礎犯罪率", "pt": "Taxa criminal base", "it": "Tasso criminale base", "ru": "Базовый уровень преступности", "ko": "기초 범죄율"},
	"income_min": {"en": "Income Min", "fr": "Revenu min", "de": "Einkommen min", "es": "Ingreso mín.", "ja": "所得下限", "pt": "Renda mín.", "it": "Reddito min", "ru": "Мин. доход", "ko": "소득 하한"},
	"income_max": {"en": "Income Max", "fr": "Revenu max", "de": "Einkommen max", "es": "Ingreso máx.", "ja": "所得上限", "pt": "Renda máx.", "it": "Reddito max", "ru": "Макс. доход", "ko": "소득 상한"},
	"saturation": {"en": "Saturation", "fr": "Saturation", "de": "Sättigung", "es": "Saturación", "ja": "飽和値", "pt": "Saturação", "it": "Saturazione", "ru": "Насыщение", "ko": "포화값"},
	"rural_household": {"en": "Rural Household", "fr": "Ménage rural", "de": "Landhaushalt", "es": "Hogar rural", "ja": "農村世帯人口", "pt": "Domicílio rural", "it": "Famiglia rurale", "ru": "Сельское домохозяйство", "ko": "농촌 가구 인구"},
	"urban_household": {"en": "Urban Household", "fr": "Ménage urbain", "de": "Stadthaushalt", "es": "Hogar urbano", "ja": "都市世帯人口", "pt": "Domicílio urbano", "it": "Famiglia urbana", "ru": "Городское домохозяйство", "ko": "도시 가구 인구"},
	"free_speed_kmh": {"en": "Free Speed", "fr": "Vitesse libre", "de": "Freie Geschwindigkeit", "es": "Velocidad libre", "ja": "自由流速度", "pt": "Velocidade livre", "it": "Velocità libera", "ru": "Свободная скорость", "ko": "자유류 속도"},
	"jam_density": {"en": "Jam Density", "fr": "Densité de bouchon", "de": "Staudichte", "es": "Densidad de atasco", "ja": "渋滞密度", "pt": "Densidade de congestionamento", "it": "Densità di congestione", "ru": "Плотность затора", "ko": "정체 밀도"},
	"free_speed_m_s": {"en": "Free Speed", "fr": "Vitesse libre", "de": "Freie Geschwindigkeit", "es": "Velocidad libre", "ja": "自由流速度", "pt": "Velocidade livre", "it": "Velocità libera", "ru": "Свободная скорость", "ko": "자유류 속도"},
	"acceleration": {"en": "Acceleration", "fr": "Accélération", "de": "Beschleunigung", "es": "Aceleración", "ja": "加速度", "pt": "Aceleração", "it": "Accelerazione", "ru": "Ускорение", "ko": "가속도"},
	"deceleration": {"en": "Deceleration", "fr": "Décélération", "de": "Verzögerung", "es": "Desaceleración", "ja": "減速度", "pt": "Desaceleração", "it": "Decelerazione", "ru": "Замедление", "ko": "감속도"},
	"max_flow": {"en": "Max Flow", "fr": "Débit max", "de": "Max. Fluss", "es": "Flujo máx.", "ja": "最大流量", "pt": "Fluxo máx.", "it": "Flusso max", "ru": "Макс. поток", "ko": "최대 유량"},
	"critical_density": {"en": "Critical Density", "fr": "Densité critique", "de": "Kritische Dichte", "es": "Densidad crítica", "ja": "臨界密度", "pt": "Densidade crítica", "it": "Densità critica", "ru": "Критическая плотность", "ko": "임계 밀도"},
	"arrival_rate": {"en": "Arrival Rate", "fr": "Taux d'arrivée", "de": "Ankunftsrate", "es": "Tasa de llegada", "ja": "到着率", "pt": "Taxa de chegada", "it": "Tasso di arrivo", "ru": "Скорость прибытия", "ko": "도착률"},
	"capacity": {"en": "Capacity", "fr": "Capacité", "de": "Kapazität", "es": "Capacidad", "ja": "交通容量", "pt": "Capacidade", "it": "Capacità", "ru": "Пропускная способность", "ko": "통행 능력"},
	"trip_rate": {"en": "Trip Rate", "fr": "Taux de déplacements", "de": "Wegerate", "es": "Tasa de viajes", "ja": "トリップ率", "pt": "Taxa de viagens", "it": "Tasso di viaggio", "ru": "Частота поездок", "ko": "통행률"},
	"trip_rate_min": {"en": "Trip Rate Min", "fr": "Taux de déplacements min", "de": "Wegerate min", "es": "Tasa de viajes mín.", "ja": "トリップ率下限", "pt": "Taxa de viagens mín.", "it": "Tasso di viaggio min", "ru": "Мин. частота поездок", "ko": "통행률 하한"},
	"trip_rate_max": {"en": "Trip Rate Max", "fr": "Taux de déplacements max", "de": "Wegerate max", "es": "Tasa de viajes máx.", "ja": "トリップ率上限", "pt": "Taxa de viagens máx.", "it": "Tasso di viaggio max", "ru": "Макс. частота поездок", "ko": "통행률 상한"},
	"time_diff_min": {"en": "Time Diff Min", "fr": "Écart temps min", "de": "Zeitdifferenz min", "es": "Dif. tiempo mín.", "ja": "時間差下限", "pt": "Dif. tempo mín.", "it": "Diff. tempo min", "ru": "Мин. разница времени", "ko": "시간차 하한"},
	"time_diff_max": {"en": "Time Diff Max", "fr": "Écart temps max", "de": "Zeitdifferenz max", "es": "Dif. tiempo máx.", "ja": "時間差上限", "pt": "Dif. tempo máx.", "it": "Diff. tempo max", "ru": "Макс. разница времени", "ko": "시간차 상한"},
	"headway_max_min": {"en": "Headway Max", "fr": "Intervalle max", "de": "Takt max", "es": "Intervalo máx.", "ja": "最大発車間隔", "pt": "Intervalo máx.", "it": "Intervallo max", "ru": "Макс. интервал", "ko": "최대 배차 간격"},
	"area_km2": {"en": "Area", "fr": "Superficie", "de": "Fläche", "es": "Área", "ja": "区域面積", "pt": "Área", "it": "Area", "ru": "Площадь", "ko": "지역 면적"},
	"speed_min_kmh": {"en": "Speed Min", "fr": "Vitesse min", "de": "Geschwindigkeit min", "es": "Velocidad mín.", "ja": "速度下限", "pt": "Velocidade mín.", "it": "Velocità min", "ru": "Мин. скорость", "ko": "속도 하한"},
	"speed_max_kmh": {"en": "Speed Max", "fr": "Vitesse max", "de": "Geschwindigkeit max", "es": "Velocidad máx.", "ja": "速度上限", "pt": "Velocidade máx.", "it": "Velocità max", "ru": "Макс. скорость", "ko": "속도 상한"},
	"power_exponent": {"en": "Power Exponent", "fr": "Exposant de puissance", "de": "Potenzexponent", "es": "Exponente de potencia", "ja": "べき指数", "pt": "Expoente de potência", "it": "Esponente di potenza", "ru": "Степенной показатель", "ko": "멱지수"},
	"flow_min": {"en": "Flow Min", "fr": "Débit min", "de": "Fluss min", "es": "Flujo mín.", "ja": "流量下限", "pt": "Fluxo mín.", "it": "Flusso min", "ru": "Мин. поток", "ko": "유량 하한"},
	"flow_max": {"en": "Flow Max", "fr": "Débit max", "de": "Fluss max", "es": "Flujo máx.", "ja": "流量上限", "pt": "Fluxo máx.", "it": "Flusso max", "ru": "Макс. поток", "ko": "유량 상한"},
	"density_min_km2": {"en": "Density Min", "fr": "Densité min", "de": "Dichte min", "es": "Densidad mín.", "ja": "密度下限", "pt": "Densidade mín.", "it": "Densità min", "ru": "Мин. плотность", "ko": "밀도 하한"},
	"density_max_km2": {"en": "Density Max", "fr": "Densité max", "de": "Dichte max", "es": "Densidad máx.", "ja": "密度上限", "pt": "Densidade máx.", "it": "Densità max", "ru": "Макс. плотность", "ko": "밀도 상한"},
	"fixed_route_cost": {"en": "Fixed Route Cost", "fr": "Coût fixe de ligne", "de": "Fixe Streckenkosten", "es": "Coste fijo de ruta", "ja": "固定路線コスト", "pt": "Custo fixo de rota", "it": "Costo fisso di linea", "ru": "Фиксированные затраты", "ko": "고정 노선 비용"},
	"strike_price": {"en": "Strike Price", "fr": "Prix d'exercice", "de": "Ausübungspreis", "es": "Precio de ejercicio", "ja": "権利行使価格", "pt": "Preço de exercício", "it": "Prezzo di esercizio", "ru": "Цена исполнения", "ko": "행사가"},
	"risk_free_rate": {"en": "Risk-Free Rate", "fr": "Taux sans risque", "de": "Risikofreier Zins", "es": "Tasa libre de riesgo", "ja": "無リスク金利", "pt": "Taxa livre de risco", "it": "Tasso privo di rischio", "ru": "Безрисковая ставка", "ko": "무위험 금리"},
	"volatility": {"en": "Volatility", "fr": "Volatilité", "de": "Volatilität", "es": "Volatilidad", "ja": "ボラティリティ", "pt": "Volatilidade", "it": "Volatilità", "ru": "Волатильность", "ko": "변동성"},
	"maturity_years": {"en": "Maturity", "fr": "Échéance", "de": "Laufzeit", "es": "Vencimiento", "ja": "満期", "pt": "Vencimento", "it": "Scadenza", "ru": "Срок", "ko": "만기"},
	"spot_min": {"en": "Spot Min", "fr": "Spot min", "de": "Spot min", "es": "Spot mín.", "ja": "株価下限", "pt": "Spot mín.", "it": "Spot min", "ru": "Мин. спот", "ko": "주가 하한"},
	"spot_max": {"en": "Spot Max", "fr": "Spot max", "de": "Spot max", "es": "Spot máx.", "ja": "株価上限", "pt": "Spot máx.", "it": "Spot max", "ru": "Макс. спот", "ko": "주가 상한"},
	"premium": {"en": "Premium", "fr": "Prime", "de": "Prämie", "es": "Prima", "ja": "プレミアム", "pt": "Prêmio", "it": "Premio", "ru": "Премия", "ko": "프리미엄"},
	"spot_price": {"en": "Spot Price", "fr": "Prix au comptant", "de": "Kassapreis", "es": "Precio al contado", "ja": "株価", "pt": "Preço à vista", "it": "Prezzo spot", "ru": "Спотовая цена", "ko": "주가"},
	"steps_max": {"en": "Steps Max", "fr": "Pas max", "de": "Schritte max", "es": "Pasos máx.", "ja": "最大ステップ数", "pt": "Passos máx.", "it": "Passi max", "ru": "Макс. шаги", "ko": "최대 걸음 수"},
	"return1": {"en": "Return 1", "fr": "Rendement 1", "de": "Rendite 1", "es": "Retorno 1", "ja": "資産1収益率", "pt": "Retorno 1", "it": "Rendimento 1", "ru": "Доходность 1", "ko": "자산1 수익률"},
	"return2": {"en": "Return 2", "fr": "Rendement 2", "de": "Rendite 2", "es": "Retorno 2", "ja": "資産2収益率", "pt": "Retorno 2", "it": "Rendimento 2", "ru": "Доходность 2", "ko": "자산2 수익률"},
	"std1": {"en": "Std 1", "fr": "Volatilité 1", "de": "Volatilität 1", "es": "Volatilidad 1", "ja": "資産1ボラティリティ", "pt": "Volatilidade 1", "it": "Volatilità 1", "ru": "Волатильность 1", "ko": "자산1 변동성"},
	"std2": {"en": "Std 2", "fr": "Volatilité 2", "de": "Volatilität 2", "es": "Volatilidad 2", "ja": "資産2ボラティリティ", "pt": "Volatilidade 2", "it": "Volatilità 2", "ru": "Волатильность 2", "ko": "자산2 변동성"},
	"correlation": {"en": "Correlation", "fr": "Corrélation", "de": "Korrelation", "es": "Correlación", "ja": "相関係数", "pt": "Correlação", "it": "Correlazione", "ru": "Корреляция", "ko": "상관계수"},
	"market_return": {"en": "Market Return", "fr": "Rendement du marché", "de": "Marktrendite", "es": "Retorno del mercado", "ja": "市場収益率", "pt": "Retorno do mercado", "it": "Rendimento di mercato", "ru": "Доходность рынка", "ko": "시장 수익률"},
	"face_value": {"en": "Face Value", "fr": "Valeur nominale", "de": "Nennwert", "es": "Valor nominal", "ja": "額面", "pt": "Valor nominal", "it": "Valore nominale", "ru": "Номинал", "ko": "액면가"},
	"coupon_rate": {"en": "Coupon Rate", "fr": "Taux de coupon", "de": "Kuponrate", "es": "Tasa de cupón", "ja": "クーポンレート", "pt": "Taxa de cupom", "it": "Tasso cedolare", "ru": "Купонная ставка", "ko": "표면금리"},
	"yield_min": {"en": "Yield Min", "fr": "Rendement min", "de": "Rendite min", "es": "Rendimiento mín.", "ja": "利回り下限", "pt": "Rendimento mín.", "it": "Rendimento min", "ru": "Мин. доходность", "ko": "수익률 하한"},
	"coordination_threshold": {"en": "Coordination Threshold", "fr": "Seuil de coordination", "de": "Koordinationsschwelle", "es": "Umbral de coordinación", "ja": "調整閾値", "pt": "Limiar de coordenação", "it": "Soglia di coordinamento", "ru": "Порог координации", "ko": "조정 임계값"},
	"initial_a": {"en": "Initial A Share", "fr": "Part initiale A", "de": "Anfangsanteil A", "es": "Proporción inicial A", "ja": "初期A比率", "pt": "Participação inicial A", "it": "Quota iniziale A", "ru": "Начальная доля A", "ko": "초기 A 비율"},
	"private_value": {"en": "Private Value", "fr": "Valeur privée", "de": "Privater Wert", "es": "Valor privado", "ja": "私的評価", "pt": "Valor privado", "it": "Valore privato", "ru": "Частная ценность", "ko": "사적 가치"},
	"bidders_min": {"en": "Bidders Min", "fr": "Enchérisseurs min", "de": "Bieter min", "es": "Postores mín.", "ja": "入札者下限", "pt": "Licitantes mín.", "it": "Offerenti min", "ru": "Мин. участников", "ko": "입찰자 하한"},
	"bidders_max": {"en": "Bidders Max", "fr": "Enchérisseurs max", "de": "Bieter max", "es": "Postores máx.", "ja": "入札者上限", "pt": "Licitantes máx.", "it": "Offerenti max", "ru": "Макс. участников", "ko": "입찰자 상한"},
	"high_productivity": {"en": "High Productivity", "fr": "Haute productivité", "de": "Hohe Produktivität", "es": "Alta productividad", "ja": "高能力産出", "pt": "Alta produtividade", "it": "Alta produttività", "ru": "Высокая производительность", "ko": "고능력 산출"},
	"low_productivity": {"en": "Low Productivity", "fr": "Basse productivité", "de": "Niedrige Produktivität", "es": "Baja productividad", "ja": "低能力産出", "pt": "Baixa produtividade", "it": "Bassa produttività", "ru": "Низкая производительность", "ko": "저능력 산출"},
	"cost_low_min": {"en": "Cost Low Min", "fr": "Coût bas min", "de": "Kosten niedrig min", "es": "Coste bajo mín.", "ja": "低コスト下限", "pt": "Custo baixo mín.", "it": "Costo basso min", "ru": "Мин. низкая стоимость", "ko": "저비용 하한"},
	"cost_low_max": {"en": "Cost Low Max", "fr": "Coût bas max", "de": "Kosten niedrig max", "es": "Coste bajo máx.", "ja": "低コスト上限", "pt": "Custo baixo máx.", "it": "Costo basso max", "ru": "Макс. низкая стоимость", "ko": "저비용 상한"},
	"demand_intercept": {"en": "Demand Intercept", "fr": "Ordonnée demande", "de": "Nachfrage-Achsenabschnitt", "es": "Intercepto demanda", "ja": "需要切片", "pt": "Intercepto da demanda", "it": "Intercetta domanda", "ru": "Пересечение спроса", "ko": "수요 절편"},
	"demand_slope": {"en": "Demand Slope", "fr": "Pente de demande", "de": "Nachfragesteigung", "es": "Pendiente demanda", "ja": "需要傾き", "pt": "Inclinação da demanda", "it": "Pendenza domanda", "ru": "Наклон спроса", "ko": "수요 기울기"},
	"supply_intercept": {"en": "Supply Intercept", "fr": "Ordonnée offre", "de": "Angebots-Achsenabschnitt", "es": "Intercepto oferta", "ja": "供給切片", "pt": "Intercepto da oferta", "it": "Intercetta offerta", "ru": "Пересечение предложения", "ko": "공급 절편"},
	"supply_slope": {"en": "Supply Slope", "fr": "Pente d'offre", "de": "Angebotssteigung", "es": "Pendiente oferta", "ja": "供給傾き", "pt": "Inclinação da oferta", "it": "Pendenza offerta", "ru": "Наклон предложения", "ko": "공급 기울기"},
	"price_max": {"en": "Price Max", "fr": "Prix max", "de": "Preis max", "es": "Precio máx.", "ja": "価格上限", "pt": "Preço máx.", "it": "Prezzo max", "ru": "Макс. цена", "ko": "가격 상한"},
	"base_quantity": {"en": "Base Quantity", "fr": "Quantité de base", "de": "Basismenge", "es": "Cantidad base", "ja": "基礎数量", "pt": "Quantidade base", "it": "Quantità base", "ru": "Базовое количество", "ko": "기초 수량"},
	"initial_price": {"en": "Initial Price", "fr": "Prix initial", "de": "Anfangspreis", "es": "Precio inicial", "ja": "初期価格", "pt": "Preço inicial", "it": "Prezzo iniziale", "ru": "Начальная цена", "ko": "초기 가격"},
	"periods": {"en": "Periods", "fr": "Périodes", "de": "Perioden", "es": "Períodos", "ja": "期数", "pt": "Períodos", "it": "Periodi", "ru": "Периоды", "ko": "기 수"},
	"savings_rate": {"en": "Savings Rate", "fr": "Taux d'épargne", "de": "Sparquote", "es": "Tasa de ahorro", "ja": "貯蓄率", "pt": "Taxa de poupança", "it": "Tasso di risparmio", "ru": "Норма сбережений", "ko": "저축률"},
	"capital_share": {"en": "Capital Share", "fr": "Part du capital", "de": "Kapitalanteil", "es": "Participación del capital", "ja": "資本シェア", "pt": "Participação do capital", "it": "Quota del capitale", "ru": "Доля капитала", "ko": "자본 몫"},
	"depreciation": {"en": "Depreciation", "fr": "Dépréciation", "de": "Abschreibung", "es": "Depreciación", "ja": "減価償却率", "pt": "Depreciação", "it": "Deprezzamento", "ru": "Амортизация", "ko": "감가상각률"},
	"initial_capital": {"en": "Initial Capital", "fr": "Capital initial", "de": "Anfangskapital", "es": "Capital inicial", "ja": "初期資本", "pt": "Capital inicial", "it": "Capitale iniziale", "ru": "Начальный капитал", "ko": "초기 자본"},
	"mpc_min": {"en": "MPC Min", "fr": "PMC min", "de": "MPC min", "es": "PMC mín.", "ja": "MPC下限", "pt": "PMC mín.", "it": "MPC min", "ru": "Мин. MPC", "ko": "MPC 하한"},
	"mpc_max": {"en": "MPC Max", "fr": "PMC max", "de": "MPC max", "es": "PMC máx.", "ja": "MPC上限", "pt": "PMC máx.", "it": "MPC max", "ru": "Макс. MPC", "ko": "MPC 상한"},
	"gov_spending": {"en": "Gov Spending", "fr": "Dépenses publiques", "de": "Staatsausgaben", "es": "Gasto público", "ja": "政府支出", "pt": "Gasto público", "it": "Spesa pubblica", "ru": "Госрасходы", "ko": "정부 지출"},
	"autonomous_spending": {"en": "Autonomous Spending", "fr": "Dépenses autonomes", "de": "Autonome Ausgaben", "es": "Gasto autónomo", "ja": "独立支出", "pt": "Gasto autônomo", "it": "Spesa autonoma", "ru": "Автономные расходы", "ko": "자율 지출"},
	"multiplier": {"en": "Multiplier", "fr": "Multiplicateur", "de": "Multiplikator", "es": "Multiplicador", "ja": "乗数", "pt": "Multiplicador", "it": "Moltiplicatore", "ru": "Мультипликатор", "ko": "승수"},
	"interest_sensitivity": {"en": "Interest Sensitivity", "fr": "Sensibilité au taux", "de": "Zinsempfindlichkeit", "es": "Sensibilidad al interés", "ja": "金利感応度", "pt": "Sensibilidade ao juro", "it": "Sensibilità al tasso", "ru": "Чувствительность к ставке", "ko": "금리 민감도"},
	"rate_max": {"en": "Rate Max", "fr": "Taux max", "de": "Zins max", "es": "Tasa máx.", "ja": "最大金利", "pt": "Taxa máx.", "it": "Tasso max", "ru": "Макс. ставка", "ko": "최대 금리"},
	"expected_inflation": {"en": "Expected Inflation", "fr": "Inflation attendue", "de": "Erwartete Inflation", "es": "Inflación esperada", "ja": "期待インフレ", "pt": "Inflação esperada", "it": "Inflazione attesa", "ru": "Ожидаемая инфляция", "ko": "기대 인플레이션"},
	"natural_unemployment": {"en": "Natural Unemployment", "fr": "Chômage naturel", "de": "Natürliche Arbeitslosigkeit", "es": "Desempleo natural", "ja": "自然失業率", "pt": "Desemprego natural", "it": "Disoccupazione naturale", "ru": "Естественная безработица", "ko": "자연 실업률"},
	"unemployment_min": {"en": "Unemployment Min", "fr": "Chômage min", "de": "Arbeitslosigkeit min", "es": "Desempleo mín.", "ja": "失業率下限", "pt": "Desemprego mín.", "it": "Disoccupazione min", "ru": "Мин. безработица", "ko": "실업률 하한"},
	"unemployment_max": {"en": "Unemployment Max", "fr": "Chômage max", "de": "Arbeitslosigkeit max", "es": "Desempleo máx.", "ja": "失業率上限", "pt": "Desemprego máx.", "it": "Disoccupazione max", "ru": "Макс. безработица", "ko": "실업률 상한"},
	"okun_coefficient": {"en": "Okun Coeff.", "fr": "Coefficient d'Okun", "de": "Okun-Koeffizient", "es": "Coef. de Okun", "ja": "オークン係数", "pt": "Coef. de Okun", "it": "Coeff. di Okun", "ru": "Коэфф. Оукена", "ko": "오쿤 계수"},
	"gdp_gap_min": {"en": "GDP Gap Min", "fr": "Écart PIB min", "de": "BIP-Lücke min", "es": "Brecha PIB mín.", "ja": "GDPギャップ下限", "pt": "Hiato PIB mín.", "it": "Gap PIL min", "ru": "Мин. разрыв ВВП", "ko": "GDP 갭 하한"},
	"gdp_gap_max": {"en": "GDP Gap Max", "fr": "Écart PIB max", "de": "BIP-Lücke max", "es": "Brecha PIB máx.", "ja": "GDPギャップ上限", "pt": "Hiato PIB máx.", "it": "Gap PIL max", "ru": "Макс. разрыв ВВП", "ko": "GDP 갭 상한"},
	"income": {"en": "Income", "fr": "Revenu", "de": "Einkommen", "es": "Ingreso", "ja": "所得", "pt": "Renda", "it": "Reddito", "ru": "Доход", "ko": "소득"},
	"alpha": {"en": "Preference α", "fr": "Préférence α", "de": "Präferenz α", "es": "Preferencia α", "ja": "選好パラメータα", "pt": "Preferência α", "it": "Preferenza α", "ru": "Параметр α", "ko": "선호 파라미터 α"},
	"price_x_min": {"en": "Price X Min", "fr": "Prix X min", "de": "Preis X min", "es": "Precio X mín.", "ja": "X価格下限", "pt": "Preço X mín.", "it": "Prezzo X min", "ru": "Мин. цена X", "ko": "X 가격 하한"},
	"price_x_max": {"en": "Price X Max", "fr": "Prix X max", "de": "Preis X max", "es": "Precio X máx.", "ja": "X価格上限", "pt": "Preço X máx.", "it": "Prezzo X max", "ru": "Макс. цена X", "ko": "X 가격 상한"},
	"price_y": {"en": "Price Y", "fr": "Prix Y", "de": "Preis Y", "es": "Precio Y", "ja": "Y価格", "pt": "Preço Y", "it": "Prezzo Y", "ru": "Цена Y", "ko": "Y 가격"},
	"utility_level": {"en": "Utility Level", "fr": "Niveau d'utilité", "de": "Nutzenniveau", "es": "Nivel de utilidad", "ja": "効用水準", "pt": "Nível de utilidade", "it": "Livello di utilità", "ru": "Уровень полезности", "ko": "효용 수준"},
	"gini_param": {"en": "Gini Param", "fr": "Paramètre de Gini", "de": "Gini-Parameter", "es": "Parámetro de Gini", "ja": "ジニ係数パラメータ", "pt": "Parâmetro de Gini", "it": "Parametro di Gini", "ru": "Параметр Джини", "ko": "지니 파라미터"},
	"principal": {"en": "Principal", "fr": "Capital", "de": "Kapital", "es": "Capital", "ja": "元金", "pt": "Principal", "it": "Capitale", "ru": "Основная сумма", "ko": "원금"},
	"annual_rate": {"en": "Annual Rate", "fr": "Taux annuel", "de": "Jahreszins", "es": "Tasa anual", "ja": "年利率", "pt": "Taxa anual", "it": "Tasso annuo", "ru": "Годовая ставка", "ko": "연이율"},
	"annual_cash_flow": {"en": "Annual Cash Flow", "fr": "Flux annuel", "de": "Jahres-Cashflow", "es": "Flujo anual", "ja": "年キャッシュフロー", "pt": "Fluxo anual", "it": "Flusso annuo", "ru": "Годовой поток", "ko": "연 현금흐름"},
	"initial_investment": {"en": "Initial Investment", "fr": "Investissement initial", "de": "Anfangsinvestition", "es": "Inversión inicial", "ja": "初期投資", "pt": "Investimento inicial", "it": "Investimento iniziale", "ru": "Начальные инвестиции", "ko": "초기 투자"},
	"rate_min": {"en": "Rate Min", "fr": "Taux min", "de": "Zins min", "es": "Tasa mín.", "ja": "金利下限", "pt": "Taxa mín.", "it": "Tasso min", "ru": "Мин. ставка", "ko": "금리 하한"},
	"fixed_cost": {"en": "Fixed Cost", "fr": "Coût fixe", "de": "Fixkosten", "es": "Coste fijo", "ja": "固定費", "pt": "Custo fixo", "it": "Costo fisso", "ru": "Постоянные издержки", "ko": "고정 비용"},
	"variable_coefficient": {"en": "Variable Cost Coeff.", "fr": "Coef. coût variable", "de": "Variable Kosten", "es": "Coef. coste variable", "ja": "変動費係数", "pt": "Coef. custo variável", "it": "Coeff. costo variabile", "ru": "Коэфф. переменных издержек", "ko": "변동비용 계수"},
	"quantity_max": {"en": "Quantity Max", "fr": "Quantité max", "de": "Menge max", "es": "Cantidad máx.", "ja": "最大生産量", "pt": "Quantidade máx.", "it": "Quantità max", "ru": "Макс. количество", "ko": "최대 생산량"},
	"elasticity_min": {"en": "Elasticity Min", "fr": "Élasticité min", "de": "Elastizität min", "es": "Elasticidad mín.", "ja": "弾性下限", "pt": "Elasticidade mín.", "it": "Elasticità min", "ru": "Мин. эластичность", "ko": "탄력성 하한"},
	"elasticity_max": {"en": "Elasticity Max", "fr": "Élasticité max", "de": "Elastizität max", "es": "Elasticidad máx.", "ja": "弾性上限", "pt": "Elasticidade máx.", "it": "Elasticità max", "ru": "Макс. эластичность", "ko": "탄력성 상한"},
	"damage_min": {"en": "Damage Min", "fr": "Dommage min", "de": "Schaden min", "es": "Daño mín.", "ja": "損害下限", "pt": "Dano mín.", "it": "Danno min", "ru": "Мин. ущерб", "ko": "피해 하한"},
	"damage_max": {"en": "Damage Max", "fr": "Dommage max", "de": "Schaden max", "es": "Daño máx.", "ja": "損害上限", "pt": "Dano máx.", "it": "Danno max", "ru": "Макс. ущерб", "ko": "피해 상한"},
	"foreign_price": {"en": "Foreign Price", "fr": "Prix étranger", "de": "Auslandspreis", "es": "Precio extranjero", "ja": "海外価格", "pt": "Preço estrangeiro", "it": "Prezzo estero", "ru": "Зарубежная цена", "ko": "해외 가격"},
	"domestic_min": {"en": "Domestic Min", "fr": "Domestique min", "de": "Inland min", "es": "Nacional mín.", "ja": "国内下限", "pt": "Nacional mín.", "it": "Domestico min", "ru": "Мин. внутренняя", "ko": "국내 하한"},
	"domestic_max": {"en": "Domestic Max", "fr": "Domestique max", "de": "Inland max", "es": "Nacional máx.", "ja": "国内上限", "pt": "Nacional máx.", "it": "Domestico max", "ru": "Макс. внутренняя", "ko": "국내 상한"},
	"confidence_bound": {"en": "Confidence Bound", "fr": "Borne de confiance", "de": "Konfidenzgrenze", "es": "Límite de confianza", "ja": "信頼限界", "pt": "Limite de confiança", "it": "Limite di confidenza", "ru": "Доверительная граница", "ko": "신뢰 경계"},
	"innovator_rate": {"en": "Innovator Coeff.", "fr": "Coeff. innovateur", "de": "Innovatorkoeffizient", "es": "Coef. innovador", "ja": "革新者係数", "pt": "Coef. inovador", "it": "Coeff. innovatore", "ru": "Коэфф. новаторов", "ko": "혁신자 계수"},
	"imitator_rate": {"en": "Imitator Coeff.", "fr": "Coeff. imitateur", "de": "Imitatorkoeffizient", "es": "Coef. imitador", "ja": "模倣者係数", "pt": "Coef. imitador", "it": "Coeff. imitatore", "ru": "Коэфф. имитаторов", "ko": "모방자 계수"},
	"distance_min_km": {"en": "Distance Min", "fr": "Distance min", "de": "Abstand min", "es": "Distancia mín.", "ja": "距離下限", "pt": "Distância mín.", "it": "Distanza min", "ru": "Мин. расстояние", "ko": "거리 하한"},
	"distance_max_km": {"en": "Distance Max", "fr": "Distance max", "de": "Abstand max", "es": "Distancia máx.", "ja": "距離上限", "pt": "Distância máx.", "it": "Distanza max", "ru": "Макс. расстояние", "ko": "거리 상한"},
	"wage_gap_max": {"en": "Wage Gap Max", "fr": "Écart salarial max", "de": "Lohnlücke max", "es": "Brecha salarial máx.", "ja": "最大賃金差", "pt": "Diferença salarial máx.", "it": "Divario salariale max", "ru": "Макс. разница зарплат", "ko": "최대 임금 격차"},
	"elasticity": {"en": "Elasticity", "fr": "Élasticité", "de": "Elastizität", "es": "Elasticidad", "ja": "弾性係数", "pt": "Elasticidade", "it": "Elasticità", "ru": "Эластичность", "ko": "탄성 계수"},
	"base_rate": {"en": "Base Rate", "fr": "Taux de base", "de": "Basisrate", "es": "Tasa base", "ja": "基礎移住率", "pt": "Taxa base", "it": "Tasso base", "ru": "Базовый уровень", "ko": "기초 이동률"},
	"urbanization_max": {"en": "Urbanization Max", "fr": "Urbanisation max", "de": "Urbanisierung max", "es": "Urbanización máx.", "ja": "都市化上限", "pt": "Urbanização máx.", "it": "Urbanizzazione max", "ru": "Макс. урбанизация", "ko": "도시화 상한"},
	"rate": {"en": "Rate", "fr": "Taux", "de": "Rate", "es": "Tasa", "ja": "成長率", "pt": "Taxa", "it": "Tasso", "ru": "Скорость", "ko": "성장률"},
	"midpoint_year": {"en": "Midpoint Year", "fr": "Année d'inflexion", "de": "Wendepunktjahr", "es": "Año de inflexión", "ja": "変曲点年", "pt": "Ano de inflexão", "it": "Anno di flesso", "ru": "Год перегиба", "ko": "변곡점 연도"},
	"migration_rate": {"en": "Migration Rate", "fr": "Taux de migration", "de": "Migrationsrate", "es": "Tasa de migración", "ja": "移住率", "pt": "Taxa de migração", "it": "Tasso di migrazione", "ru": "Скорость миграции", "ko": "이동률"},
	"rural_initial": {"en": "Initial Rural", "fr": "Rural initial", "de": "Anfang Land", "es": "Rural inicial", "ja": "初期農村人口", "pt": "Rural inicial", "it": "Rurale iniziale", "ru": "Начальное сельское", "ko": "초기 농촌 인구"},
	"urban_initial": {"en": "Initial Urban", "fr": "Urbain initial", "de": "Anfang Stadt", "es": "Urbano inicial", "ja": "初期都市人口", "pt": "Urbano inicial", "it": "Urbano iniziale", "ru": "Начальное городское", "ko": "초기 도시 인구"},
	"flow_constant": {"en": "Flow Constant", "fr": "Constante de flux", "de": "Flusskonstante", "es": "Constante de flujo", "ja": "流動係数", "pt": "Constante de fluxo", "it": "Costante di flusso", "ru": "Константа потока", "ko": "유동 계수"},
	"decay_coefficient": {"en": "Decay Coeff.", "fr": "Coefficient de décroissance", "de": "Abklingkoeffizient", "es": "Coef. de decaimiento", "ja": "減衰係数", "pt": "Coef. de decaimento", "it": "Coeff. di decadimento", "ru": "Коэфф. затухания", "ko": "감쇠 계수"},
	"initial_rate": {"en": "Initial Rate", "fr": "Taux initial", "de": "Anfangsrate", "es": "Tasa inicial", "ja": "初期移住率", "pt": "Taxa inicial", "it": "Tasso iniziale", "ru": "Начальная скорость", "ko": "초기 이동률"},
	"network_effect": {"en": "Network Effect", "fr": "Effet de réseau", "de": "Netzwerkeffekt", "es": "Efecto de red", "ja": "ネットワーク効果", "pt": "Efeito de rede", "it": "Effetto di rete", "ru": "Сетевой эффект", "ko": "네트워크 효과"},
	"emigration_max": {"en": "Emigration Max", "fr": "Émigration max", "de": "Auswanderung max", "es": "Emigración máx.", "ja": "最大移民率", "pt": "Emigração máx.", "it": "Emigrazione max", "ru": "Макс. эмиграция", "ko": "최대 이민률"},
	"steepness": {"en": "Steepness", "fr": "Pente", "de": "Steilheit", "es": "Pendiente", "ja": "傾き", "pt": "Inclinação", "it": "Ripidità", "ru": "Крутизна", "ko": "기울기"},
	"crisis_min": {"en": "Crisis Min", "fr": "Crise min", "de": "Krise min", "es": "Crisis mín.", "ja": "危機下限", "pt": "Crise mín.", "it": "Crisi min", "ru": "Мин. кризис", "ko": "위기 하한"},
	"crisis_max": {"en": "Crisis Max", "fr": "Crise max", "de": "Krise max", "es": "Crisis máx.", "ja": "危機上限", "pt": "Crise máx.", "it": "Crisi max", "ru": "Макс. кризис", "ko": "위기 상한"},
	"origin_population": {"en": "Origin Population", "fr": "Population d'origine", "de": "Herkunftsbevölkerung", "es": "Población de origen", "ja": "出身地人口", "pt": "População de origem", "it": "Popolazione di origine", "ru": "Население источника", "ko": "출발지 인구"},
	"gdp_min": {"en": "GDP Min", "fr": "PIB min", "de": "BIP min", "es": "PIB mín.", "ja": "GDP下限", "pt": "PIB mín.", "it": "PIL min", "ru": "Мин. ВВП", "ko": "GDP 하한"},
	"gdp_max": {"en": "GDP Max", "fr": "PIB max", "de": "BIP max", "es": "PIB máx.", "ja": "GDP上限", "pt": "PIB máx.", "it": "PIL max", "ru": "Макс. ВВП", "ko": "GDP 상한"},
	"coefficient": {"en": "Coefficient", "fr": "Coefficient", "de": "Koeffizient", "es": "Coeficiente", "ja": "係数", "pt": "Coeficiente", "it": "Coefficiente", "ru": "Коэффициент", "ko": "계수"},
	"intercept": {"en": "Intercept", "fr": "Ordonnée", "de": "Achsenabschnitt", "es": "Intercepto", "ja": "切片", "pt": "Intercepto", "it": "Intercetta", "ru": "Пересечение", "ko": "절편"},
	"initial_diaspora": {"en": "Initial Diaspora", "fr": "Diaspora initiale", "de": "Anfangsdiaspora", "es": "Diáspora inicial", "ja": "初期ディアスポラ", "pt": "Diáspora inicial", "it": "Diaspora iniziale", "ru": "Начальная диаспора", "ko": "초기 디아스포라"},
	"years_abroad_max": {"en": "Years Abroad Max", "fr": "Années à l'étranger max", "de": "Auslandsjahre max", "es": "Años fuera máx.", "ja": "最長在外年数", "pt": "Anos fora máx.", "it": "Anni all'estero max", "ru": "Макс. лет за границей", "ko": "최장 해외 체류 연수"},
	"rise_min_cm": {"en": "Rise Min", "fr": "Hausse min", "de": "Anstieg min", "es": "Aumento mín.", "ja": "海面上昇下限", "pt": "Aumento mín.", "it": "Aumento min", "ru": "Мин. подъём", "ko": "해수면 상승 하한"},
	"rise_max_cm": {"en": "Rise Max", "fr": "Hausse max", "de": "Anstieg max", "es": "Aumento máx.", "ja": "海面上昇上限", "pt": "Aumento máx.", "it": "Aumento max", "ru": "Макс. подъём", "ko": "해수면 상승 상한"},
	"coastal_population": {"en": "Coastal Population", "fr": "Population côtière", "de": "Küstenbevölkerung", "es": "Población costera", "ja": "沿岸人口", "pt": "População costeira", "it": "Popolazione costiera", "ru": "Прибрежное население", "ko": "연안 인구"},
	"assimilation_rate": {"en": "Assimilation Rate", "fr": "Taux d'assimilation", "de": "Assimilationsrate", "es": "Tasa de asimilación", "ja": "同化率", "pt": "Taxa de assimilação", "it": "Tasso di assimilazione", "ru": "Скорость ассимиляции", "ko": "동화 속도"},
	"temptation_min": {"en": "Temptation Min", "fr": "Tentation min", "de": "Versuchung min", "es": "Tentación mín.", "ja": "裏切り誘惑下限", "pt": "Tentação mín.", "it": "Tentazione min", "ru": "Мин. искушение", "ko": "배신 유혹 하한"},
	"temptation_max": {"en": "Temptation Max", "fr": "Tentation max", "de": "Versuchung max", "es": "Tentación máx.", "ja": "裏切り誘惑上限", "pt": "Tentação máx.", "it": "Tentazione max", "ru": "Макс. искушение", "ko": "배신 유혹 상한"},
	"temptation": {"en": "Temptation", "fr": "Tentation", "de": "Versuchung", "es": "Tentación", "ja": "裏切り誘惑", "pt": "Tentação", "it": "Tentazione", "ru": "Искушение", "ko": "배신 유혹"},
	"reward": {"en": "Reward", "fr": "Récompense", "de": "Belohnung", "es": "Recompensa", "ja": "協力利得", "pt": "Recompensa", "it": "Ricompensa", "ru": "Награда", "ko": "협력 보수"},
	"punishment": {"en": "Punishment", "fr": "Punition", "de": "Bestrafung", "es": "Castigo", "ja": "相互裏切り利得", "pt": "Punição", "it": "Punizione", "ru": "Наказание", "ko": "상호 배신 보수"},
	"swerve_payoff_min": {"en": "Swerve Min", "fr": "Céder min", "de": "Ausweichen min", "es": "Ceder mín.", "ja": "回避利得下限", "pt": "Ceder mín.", "it": "Cedere min", "ru": "Мин. уступка", "ko": "회피 보수 하한"},
	"swerve_payoff_max": {"en": "Swerve Max", "fr": "Céder max", "de": "Ausweichen max", "es": "Ceder máx.", "ja": "回避利得上限", "pt": "Ceder máx.", "it": "Cedere max", "ru": "Макс. уступка", "ko": "회피 보수 상한"},
	"crash_payoff": {"en": "Crash Payoff", "fr": "Gain de collision", "de": "Crash-Auszahlung", "es": "Pago de choque", "ja": "衝突利得", "pt": "Ganho de colisão", "it": "Payoff di collisione", "ru": "Выигрыш при столкновении", "ko": "충돌 보수"},
	"win_payoff": {"en": "Win Payoff", "fr": "Gain de victoire", "de": "Sieg-Auszahlung", "es": "Pago de victoria", "ja": "勝利利得", "pt": "Ganho de vitória", "it": "Payoff di vittoria", "ru": "Выигрыш победы", "ko": "승리 보수"},
	"risk_min": {"en": "Risk Min", "fr": "Risque min", "de": "Risiko min", "es": "Riesgo mín.", "ja": "リスク下限", "pt": "Risco mín.", "it": "Rischio min", "ru": "Мин. риск", "ko": "위험 하한"},
	"risk_max": {"en": "Risk Max", "fr": "Risque max", "de": "Risiko max", "es": "Riesgo máx.", "ja": "リスク上限", "pt": "Risco máx.", "it": "Rischio max", "ru": "Макс. риск", "ko": "위험 상한"},
	"stag_payoff": {"en": "Stag Payoff", "fr": "Gain du cerf", "de": "Hirsch-Auszahlung", "es": "Pago del ciervo", "ja": "シカ利得", "pt": "Ganho do veado", "it": "Payoff del cervo", "ru": "Выигрыш оленя", "ko": "사슴 보수"},
	"hare_payoff": {"en": "Hare Payoff", "fr": "Gain du lièvre", "de": "Hase-Auszahlung", "es": "Pago de la liebre", "ja": "ウサギ利得", "pt": "Ganho da lebre", "it": "Payoff della lepre", "ru": "Выигрыш зайца", "ko": "토끼 보수"},
	"threshold_min": {"en": "Threshold Min", "fr": "Seuil min", "de": "Schwelle min", "es": "Umbral mín.", "ja": "受容閾値下限", "pt": "Limiar mín.", "it": "Soglia min", "ru": "Мин. порог", "ko": "수용 임계 하한"},
	"threshold_max": {"en": "Threshold Max", "fr": "Seuil max", "de": "Schwelle max", "es": "Umbral máx.", "ja": "受容閾値上限", "pt": "Limiar máx.", "it": "Soglia max", "ru": "Макс. порог", "ko": "수용 임계 상한"},
	"total_amount": {"en": "Total Amount", "fr": "Montant total", "de": "Gesamtbetrag", "es": "Monto total", "ja": "総額", "pt": "Montante total", "it": "Importo totale", "ru": "Общая сумма", "ko": "총액"},
	"altruism_min": {"en": "Altruism Min", "fr": "Altruisme min", "de": "Altruismus min", "es": "Altruismo mín.", "ja": "利他下限", "pt": "Altruísmo mín.", "it": "Altruismo min", "ru": "Мин. альтруизм", "ko": "이타성 하한"},
	"altruism_max": {"en": "Altruism Max", "fr": "Altruisme max", "de": "Altruismus max", "es": "Altruismo máx.", "ja": "利他上限", "pt": "Altruísmo máx.", "it": "Altruismo max", "ru": "Макс. альтруизм", "ko": "이타성 상한"},
	"multiplier_min": {"en": "Multiplier Min", "fr": "Multiplicateur min", "de": "Multiplikator min", "es": "Multiplicador mín.", "ja": "倍率下限", "pt": "Multiplicador mín.", "it": "Moltiplicatore min", "ru": "Мин. множитель", "ko": "배율 하한"},
	"multiplier_max": {"en": "Multiplier Max", "fr": "Multiplicateur max", "de": "Multiplikator max", "es": "Multiplicador máx.", "ja": "倍率上限", "pt": "Multiplicador máx.", "it": "Moltiplicatore max", "ru": "Макс. множитель", "ko": "배율 상한"},
	"group_size": {"en": "Group Size", "fr": "Taille du groupe", "de": "Gruppengröße", "es": "Tamaño del grupo", "ja": "集団規模", "pt": "Tamanho do grupo", "it": "Dimensione del gruppo", "ru": "Размер группы", "ko": "집단 규모"},
	"rounds": {"en": "Rounds", "fr": "Manches", "de": "Runden", "es": "Rondas", "ja": "ラウンド数", "pt": "Rodadas", "it": "Round", "ru": "Раунды", "ko": "라운드 수"},
	"sucker": {"en": "Sucker Payoff", "fr": "Gain du pigeon", "de": "Sucker-Auszahlung", "es": "Pago del tonto", "ja": "カモ利得", "pt": "Ganho do otário", "it": "Payoff del fesso", "ru": "Выигрыш простака", "ko": "속임 당한 보수"},
	"benefit": {"en": "Benefit", "fr": "Bénéfice", "de": "Nutzen", "es": "Beneficio", "ja": "協力利益", "pt": "Benefício", "it": "Beneficio", "ru": "Выгода", "ko": "협력 이익"},
	"cooperation_cost": {"en": "Cooperation Cost", "fr": "Coût de coopération", "de": "Kooperationskosten", "es": "Coste de cooperación", "ja": "協力コスト", "pt": "Custo de cooperação", "it": "Costo di cooperazione", "ru": "Издержки кооперации", "ko": "협력 비용"},
	"initial_cooperators": {"en": "Initial Cooperators", "fr": "Coopérateurs initiaux", "de": "Anfangskooperateure", "es": "Cooperadores iniciales", "ja": "初期協力者比率", "pt": "Cooperadores iniciais", "it": "Cooperatori iniziali", "ru": "Начальные кооператоры", "ko": "초기 협력자 비율"},
	"time": {"en": "Time", "fr": "Temps", "de": "Zeit", "es": "Tiempo", "ja": "時間", "pt": "Tempo", "it": "Tempo", "ru": "Время", "ko": "시간"},
	"resource_value": {"en": "Resource Value", "fr": "Valeur de ressource", "de": "Ressourcenwert", "es": "Valor del recurso", "ja": "資源価値", "pt": "Valor do recurso", "it": "Valore della risorsa", "ru": "Ценность ресурса", "ko": "자원 가치"},
	"cost_min": {"en": "Cost Min", "fr": "Coût min", "de": "Kosten min", "es": "Coste mín.", "ja": "コスト下限", "pt": "Custo mín.", "it": "Costo min", "ru": "Мин. издержки", "ko": "비용 하한"},
	"cost_max": {"en": "Cost Max", "fr": "Coût max", "de": "Kosten max", "es": "Coste máx.", "ja": "コスト上限", "pt": "Custo máx.", "it": "Costo max", "ru": "Макс. издержки", "ko": "비용 상한"},
	"growth_constant": {"en": "Growth Constant", "fr": "Constante de croissance", "de": "Wachstumskonstante", "es": "Constante de crecimiento", "ja": "成長定数", "pt": "Constante de crescimento", "it": "Costante di crescita", "ru": "Константа роста", "ko": "성장 상수"},
	"gain": {"en": "Gain K", "fr": "Gain K", "de": "Verstärkung K", "es": "Ganancia K", "ja": "ゲインK", "pt": "Ganho K", "it": "Guadagno K", "ru": "Усиление K", "ko": "이득 K"},
	"time_constant": {"en": "Time Constant", "fr": "Constante de temps", "de": "Zeitkonstante", "es": "Constante de tiempo", "ja": "時定数", "pt": "Constante de tempo", "it": "Costante di tempo", "ru": "Постоянная времени", "ko": "시정수"},
	"seconds": {"en": "Seconds", "fr": "Secondes", "de": "Sekunden", "es": "Segundos", "ja": "時間", "pt": "Segundos", "it": "Secondi", "ru": "Секунды", "ko": "시간"},
	"natural_freq": {"en": "Natural Frequency", "fr": "Fréquence propre", "de": "Eigenfrequenz", "es": "Frecuencia natural", "ja": "固有周波数", "pt": "Frequência natural", "it": "Frequenza naturale", "ru": "Собственная частота", "ko": "고유 주파수"},
	"damping_ratio": {"en": "Damping Ratio", "fr": "Taux d'amortissement", "de": "Dämpfungsgrad", "es": "Razón de amortiguamiento", "ja": "減衰比", "pt": "Razão de amortecimento", "it": "Rapporto di smorzamento", "ru": "Коэфф. демпфирования", "ko": "감쇠비"},
	"zeta_min": {"en": "ζ Min", "fr": "ζ min", "de": "ζ min", "es": "ζ mín.", "ja": "ζ下限", "pt": "ζ mín.", "it": "ζ min", "ru": "Мин. ζ", "ko": "ζ 하한"},
	"zeta_max": {"en": "ζ Max", "fr": "ζ max", "de": "ζ max", "es": "ζ máx.", "ja": "ζ上限", "pt": "ζ máx.", "it": "ζ max", "ru": "Макс. ζ", "ko": "ζ 상한"},
	"kp": {"en": "Kp", "fr": "Kp", "de": "Kp", "es": "Kp", "ja": "比例Kp", "pt": "Kp", "it": "Kp", "ru": "Kp", "ko": "비례 Kp"},
	"ki": {"en": "Ki", "fr": "Ki", "de": "Ki", "es": "Ki", "ja": "積分Ki", "pt": "Ki", "it": "Ki", "ru": "Ki", "ko": "적분 Ki"},
	"kd": {"en": "Kd", "fr": "Kd", "de": "Kd", "es": "Kd", "ja": "微分Kd", "pt": "Kd", "it": "Kd", "ru": "Kd", "ko": "미분 Kd"},
	"plant_tau": {"en": "Plant τ", "fr": "Constante de temps du système", "de": "Strecke τ", "es": "τ de la planta", "ja": "プラント時定数", "pt": "τ da planta", "it": "τ dell'impianto", "ru": "τ объекта", "ko": "플랜트 시정수"},
	"plant_gain": {"en": "Plant Gain", "fr": "Gain du système", "de": "Streckenverstärkung", "es": "Ganancia de la planta", "ja": "プラントゲイン", "pt": "Ganho da planta", "it": "Guadagno dell'impianto", "ru": "Усиление объекта", "ko": "플랜트 이득"},
	"pole_a": {"en": "Pole a", "fr": "Pôle a", "de": "Pol a", "es": "Polo a", "ja": "極a", "pt": "Polo a", "it": "Polo a", "ru": "Полюс a", "ko": "극점 a"},
	"gain_max": {"en": "Gain Max", "fr": "Gain max", "de": "Verstärkung max", "es": "Ganancia máx.", "ja": "最大ゲイン", "pt": "Ganho máx.", "it": "Guadagno max", "ru": "Макс. усиление", "ko": "최대 이득"},
	"w_min": {"en": "ω Min", "fr": "ω min", "de": "ω min", "es": "ω mín.", "ja": "周波数下限", "pt": "ω mín.", "it": "ω min", "ru": "Мин. ω", "ko": "주파수 하한"},
	"w_max": {"en": "ω Max", "fr": "ω max", "de": "ω max", "es": "ω máx.", "ja": "周波数上限", "pt": "ω máx.", "it": "ω max", "ru": "Макс. ω", "ko": "주파수 상한"},
	"gain_min": {"en": "Gain Min", "fr": "Gain min", "de": "Verstärkung min", "es": "Ganancia mín.", "ja": "ゲイン下限", "pt": "Ganho mín.", "it": "Guadagno min", "ru": "Мин. усиление", "ko": "이득 하한"},
	"alpha_min": {"en": "α Min", "fr": "α min", "de": "α min", "es": "α mín.", "ja": "α下限", "pt": "α mín.", "it": "α min", "ru": "Мин. α", "ko": "α 하한"},
	"alpha_max": {"en": "α Max", "fr": "α max", "de": "α max", "es": "α máx.", "ja": "α上限", "pt": "α máx.", "it": "α max", "ru": "Макс. α", "ko": "α 상한"},
	"x1_initial": {"en": "Initial x1", "fr": "x1 initial", "de": "Anfang x1", "es": "x1 inicial", "ja": "初期x1", "pt": "x1 inicial", "it": "x1 iniziale", "ru": "Начальное x1", "ko": "초기 x1"},
	"x2_initial": {"en": "Initial x2", "fr": "x2 initial", "de": "Anfang x2", "es": "x2 inicial", "ja": "初期x2", "pt": "x2 inicial", "it": "x2 iniziale", "ru": "Начальное x2", "ko": "초기 x2"},
	"a11": {"en": "a11", "fr": "a11", "de": "a11", "es": "a11", "ja": "a11", "pt": "a11", "it": "a11", "ru": "a11", "ko": "a11"},
	"a12": {"en": "a12", "fr": "a12", "de": "a12", "es": "a12", "ja": "a12", "pt": "a12", "it": "a12", "ru": "a12", "ko": "a12"},
	"a21": {"en": "a21", "fr": "a21", "de": "a21", "es": "a21", "ja": "a21", "pt": "a21", "it": "a21", "ru": "a21", "ko": "a21"},
	"a22": {"en": "a22", "fr": "a22", "de": "a22", "es": "a22", "ja": "a22", "pt": "a22", "it": "a22", "ru": "a22", "ko": "a22"},
	"q_weight": {"en": "Weight Q", "fr": "Poids Q", "de": "Gewicht Q", "es": "Peso Q", "ja": "重みQ", "pt": "Peso Q", "it": "Peso Q", "ru": "Вес Q", "ko": "가중치 Q"},
	"r_weight": {"en": "Weight R", "fr": "Poids R", "de": "Gewicht R", "es": "Peso R", "ja": "重みR", "pt": "Peso R", "it": "Peso R", "ru": "Вес R", "ko": "가중치 R"},
	"observer_gain": {"en": "Observer Gain", "fr": "Gain d'observateur", "de": "Beobachterverstärkung", "es": "Ganancia del observador", "ja": "観測器ゲイン", "pt": "Ganho do observador", "it": "Guadagno dell'osservatore", "ru": "Усиление наблюдателя", "ko": "관측기 이득"},
	"true_state": {"en": "True State", "fr": "État réel", "de": "Wahrer Zustand", "es": "Estado real", "ja": "真の状態", "pt": "Estado real", "it": "Stato reale", "ru": "Истинное состояние", "ko": "실제 상태"},
	"estimated_state": {"en": "Initial Estimate", "fr": "Estimation initiale", "de": "Anfangsschätzung", "es": "Estimación inicial", "ja": "初期推定", "pt": "Estimativa inicial", "it": "Stima iniziale", "ru": "Начальная оценка", "ko": "초기 추정"},
	"actuator_limit": {"en": "Actuator Limit", "fr": "Limite d'actionneur", "de": "Stellgliedbegrenzung", "es": "Límite del actuador", "ja": "アクチュエータ制限", "pt": "Limite do atuador", "it": "Limite dell'attuatore", "ru": "Ограничение привода", "ko": "액추에이터 한계"},
	"amplitude": {"en": "Amplitude", "fr": "Amplitude", "de": "Amplitude", "es": "Amplitud", "ja": "振幅", "pt": "Amplitude", "it": "Ampiezza", "ru": "Амплитуда", "ko": "진폭"},
	"freq_hz": {"en": "Frequency", "fr": "Fréquence", "de": "Frequenz", "es": "Frecuencia", "ja": "周波数", "pt": "Frequência", "it": "Frequenza", "ru": "Частота", "ko": "주파수"},
	"phase_deg": {"en": "Phase", "fr": "Phase", "de": "Phase", "es": "Fase", "ja": "位相", "pt": "Fase", "it": "Fase", "ru": "Фаза", "ko": "위상"},
	"harmonics": {"en": "Harmonics", "fr": "Harmoniques", "de": "Harmonische", "es": "Armónicos", "ja": "高調波数", "pt": "Harmônicos", "it": "Armoniche", "ru": "Гармоники", "ko": "고조파 수"},
	"carrier_hz": {"en": "Carrier Freq", "fr": "Fréquence porteuse", "de": "Trägerfrequenz", "es": "Frecuencia portadora", "ja": "搬送周波数", "pt": "Frequência portadora", "it": "Frequenza portante", "ru": "Несущая частота", "ko": "반송파 주파수"},
	"message_hz": {"en": "Message Freq", "fr": "Fréquence message", "de": "Nachrichtenfrequenz", "es": "Frecuencia de mensaje", "ja": "メッセージ周波数", "pt": "Frequência da mensagem", "it": "Frequenza messaggio", "ru": "Частота сообщения", "ko": "메시지 주파수"},
	"modulation_index": {"en": "Modulation Index", "fr": "Indice de modulation", "de": "Modulationsindex", "es": "Índice de modulación", "ja": "変調指数", "pt": "Índice de modulação", "it": "Indice di modulazione", "ru": "Индекс модуляции", "ko": "변조 지수"},
	"sampling_rate_hz": {"en": "Sampling Rate", "fr": "Fréquence d'échantillonnage", "de": "Abtastrate", "es": "Frecuencia de muestreo", "ja": "サンプリング周波数", "pt": "Taxa de amostragem", "it": "Frequenza di campionamento", "ru": "Частота дискретизации", "ko": "샘플링률"},
	"signal_min_hz": {"en": "Signal Freq Min", "fr": "Fréquence signal min", "de": "Signalfrequenz min", "es": "Frecuencia señal mín.", "ja": "信号周波数下限", "pt": "Frequência sinal mín.", "it": "Frequenza segnale min", "ru": "Мин. частота сигнала", "ko": "신호 주파수 하한"},
	"signal_max_hz": {"en": "Signal Freq Max", "fr": "Fréquence signal max", "de": "Signalfrequenz max", "es": "Frecuencia señal máx.", "ja": "信号周波数上限", "pt": "Frequência sinal máx.", "it": "Frequenza segnale max", "ru": "Макс. частота сигнала", "ko": "신호 주파수 상한"},
	"cutoff_hz": {"en": "Cutoff Frequency", "fr": "Fréquence de coupure", "de": "Grenzfrequenz", "es": "Frecuencia de corte", "ja": "カットオフ周波数", "pt": "Frequência de corte", "it": "Frequenza di taglio", "ru": "Частота среза", "ko": "차단 주파수"},
	"order": {"en": "Order", "fr": "Ordre", "de": "Ordnung", "es": "Orden", "ja": "次数", "pt": "Ordem", "it": "Ordine", "ru": "Порядок", "ko": "차수"},
	"pulse_width": {"en": "Pulse Width", "fr": "Largeur d'impulsion", "de": "Pulsbreite", "es": "Ancho de pulso", "ja": "パルス幅", "pt": "Largura de pulso", "it": "Larghezza dell'impulso", "ru": "Ширина импульса", "ko": "펄스 폭"},
	"delay_samples": {"en": "Delay Samples", "fr": "Échantillons de retard", "de": "Verzögerungssamples", "es": "Muestras de retardo", "ja": "遅延サンプル", "pt": "Amostras de atraso", "it": "Campioni di ritardo", "ru": "Отсчёты задержки", "ko": "지연 샘플"},
	"window_size": {"en": "Window Size", "fr": "Taille de fenêtre", "de": "Fenstergröße", "es": "Tamaño de ventana", "ja": "窓サイズ", "pt": "Tamanho da janela", "it": "Dimensione finestra", "ru": "Размер окна", "ko": "윈도우 크기"},
	"bits_max": {"en": "Bits Max", "fr": "Bits max", "de": "Bits max", "es": "Bits máx.", "ja": "最大ビット数", "pt": "Bits máx.", "it": "Bit max", "ru": "Макс. бит", "ko": "최대 비트 수"},
	"length_nm": {"en": "Well Width", "fr": "Largeur du puits", "de": "Topfbreite", "es": "Ancho del pozo", "ja": "井戸幅", "pt": "Largura do poço", "it": "Larghezza della buca", "ru": "Ширина ямы", "ko": "우물 폭"},
	"dp_min": {"en": "Δp Min", "fr": "Δp min", "de": "Δp min", "es": "Δp mín.", "ja": "Δp下限", "pt": "Δp mín.", "it": "Δp min", "ru": "Мин. Δp", "ko": "Δp 하한"},
	"dp_max": {"en": "Δp Max", "fr": "Δp max", "de": "Δp max", "es": "Δp máx.", "ja": "Δp上限", "pt": "Δp máx.", "it": "Δp max", "ru": "Макс. Δp", "ko": "Δp 상한"},
	"level_max": {"en": "Level Max", "fr": "Niveau max", "de": "Niveau max", "es": "Nivel máx.", "ja": "最大準位", "pt": "Nível máx.", "it": "Livello max", "ru": "Макс. уровень", "ko": "최대 준위"},
	"width_max_nm": {"en": "Width Max", "fr": "Largeur max", "de": "Breite max", "es": "Ancho máx.", "ja": "最大幅", "pt": "Largura máx.", "it": "Larghezza max", "ru": "Макс. ширина", "ko": "최대 폭"},
	"angular_freq": {"en": "Angular Frequency", "fr": "Fréquence angulaire", "de": "Kreisfrequenz", "es": "Frecuencia angular", "ja": "角周波数", "pt": "Frequência angular", "it": "Frequenza angolare", "ru": "Угловая частота", "ko": "각주파수"},
	"initial_position": {"en": "Initial Position", "fr": "Position initiale", "de": "Anfangsposition", "es": "Posición inicial", "ja": "初期位置", "pt": "Posição inicial", "it": "Posizione iniziale", "ru": "Начальное положение", "ko": "초기 위치"},
	"initial_width": {"en": "Initial Width", "fr": "Largeur initiale", "de": "Anfangsbreite", "es": "Ancho inicial", "ja": "初期幅", "pt": "Largura inicial", "it": "Larghezza iniziale", "ru": "Начальная ширина", "ko": "초기 폭"},
	"rabi_frequency": {"en": "Rabi Frequency", "fr": "Fréquence de Rabi", "de": "Rabi-Frequenz", "es": "Frecuencia de Rabi", "ja": "ラビ周波数", "pt": "Frequência de Rabi", "it": "Frequenza di Rabi", "ru": "Частота Раби", "ko": "라비 주파수"},
	"population_i": {"en": "Population i", "fr": "Population i", "de": "Bevölkerung i", "es": "Población i", "ja": "人口i", "pt": "População i", "it": "Popolazione i", "ru": "Население i", "ko": "지역 i 인구"},
	"population_j": {"en": "Population j", "fr": "Population j", "de": "Bevölkerung j", "es": "Población j", "ja": "人口j", "pt": "População j", "it": "Popolazione j", "ru": "Население j", "ko": "지역 j 인구"},
	"gravity_constant": {"en": "Gravity Constant", "fr": "Constante de gravité", "de": "Gravitationskonstante", "es": "Constante de gravedad", "ja": "引力定数", "pt": "Constante de gravidade", "it": "Costante di gravità", "ru": "Гравитационная постоянная", "ko": "중력 상수"},
	"wavelength_min_nm": {"en": "Wavelength Min", "fr": "Longueur d'onde min", "de": "Wellenlänge min", "es": "Longitud de onda mín.", "ja": "波長下限", "pt": "Comprimento mín.", "it": "Lunghezza d'onda min", "ru": "Мин. длина волны", "ko": "파장 하한"},
	"wavelength_max_nm": {"en": "Wavelength Max", "fr": "Longueur d'onde max", "de": "Wellenlänge max", "es": "Longitud de onda máx.", "ja": "波長上限", "pt": "Comprimento máx.", "it": "Lunghezza d'onda max", "ru": "Макс. длина волны", "ko": "파장 상한"},
	"finesse_coefficient": {"en": "Finesse", "fr": "Finesse", "de": "Finesse", "es": "Finesse", "ja": "フィネス", "pt": "Finesse", "it": "Finesse", "ru": "Резкость", "ko": "피네스"},
	"source_freq_hz": {"en": "Source Frequency", "fr": "Fréquence source", "de": "Quellfrequenz", "es": "Frecuencia fuente", "ja": "音源周波数", "pt": "Frequência da fonte", "it": "Frequenza sorgente", "ru": "Частота источника", "ko": "음원 주파수"},
	"velocity_min_m_s": {"en": "Velocity Min", "fr": "Vitesse min", "de": "Geschwindigkeit min", "es": "Velocidad mín.", "ja": "速度下限", "pt": "Velocidade mín.", "it": "Velocità min", "ru": "Мин. скорость", "ko": "속도 하한"},
	"velocity_max_m_s": {"en": "Velocity Max", "fr": "Vitesse max", "de": "Geschwindigkeit max", "es": "Velocidad máx.", "ja": "速度上限", "pt": "Velocidade máx.", "it": "Velocità max", "ru": "Макс. скорость", "ko": "속도 상한"},
	"sound_power_level_db": {"en": "Sound Power Level", "fr": "Niveau de puissance", "de": "Schallleistungspegel", "es": "Nivel de potencia sonora", "ja": "音響パワーレベル", "pt": "Nível de potência sonora", "it": "Livello di potenza sonora", "ru": "Уровень звуковой мощности", "ko": "음향 파워 레벨"},
	"harmonic_max": {"en": "Harmonic Max", "fr": "Harmonique max", "de": "Harmonische max", "es": "Armónico máx.", "ja": "最大高調波", "pt": "Harmônico máx.", "it": "Armonica max", "ru": "Макс. гармоника", "ko": "최대 고조파"},
	"linear_density": {"en": "Linear Density", "fr": "Masse linéique", "de": "Liniendichte", "es": "Densidad lineal", "ja": "線密度", "pt": "Densidade linear", "it": "Densità lineare", "ru": "Линейная плотность", "ko": "선밀도"},
	"length_min_m": {"en": "Length Min", "fr": "Longueur min", "de": "Länge min", "es": "Longitud mín.", "ja": "長さ下限", "pt": "Comprimento mín.", "it": "Lunghezza min", "ru": "Мин. длина", "ko": "길이 하한"},
	"density_min": {"en": "Density Min", "fr": "Masse volumique min", "de": "Dichte min", "es": "Densidad mín.", "ja": "密度下限", "pt": "Densidade mín.", "it": "Densità min", "ru": "Мин. плотность", "ko": "밀도 하한"},
	"density_max": {"en": "Density Max", "fr": "Masse volumique max", "de": "Dichte max", "es": "Densidad máx.", "ja": "密度上限", "pt": "Densidade máx.", "it": "Densità max", "ru": "Макс. плотность", "ko": "밀도 상한"},
	"speed_m_s": {"en": "Sound Speed", "fr": "Vitesse du son", "de": "Schallgeschwindigkeit", "es": "Velocidad del sonido", "ja": "音速", "pt": "Velocidade do som", "it": "Velocità del suono", "ru": "Скорость звука", "ko": "음속"},
	"room_volume_m3": {"en": "Room Volume", "fr": "Volume de la pièce", "de": "Raumvolumen", "es": "Volumen de la sala", "ja": "部屋容積", "pt": "Volume da sala", "it": "Volume della stanza", "ru": "Объём помещения", "ko": "방 부피"},
	"absorption_coefficient": {"en": "Absorption Coeff.", "fr": "Coefficient d'absorption", "de": "Absorptionsgrad", "es": "Coef. de absorción", "ja": "吸音率", "pt": "Coef. de absorção", "it": "Coeff. di assorbimento", "ru": "Коэфф. поглощения", "ko": "흡음 계수"},
	"area_min_m2": {"en": "Area Min", "fr": "Superficie min", "de": "Fläche min", "es": "Área mín.", "ja": "面積下限", "pt": "Área mín.", "it": "Area min", "ru": "Мин. площадь", "ko": "면적 하한"},
	"area_max_m2": {"en": "Area Max", "fr": "Superficie max", "de": "Fläche max", "es": "Área máx.", "ja": "面積上限", "pt": "Área máx.", "it": "Area max", "ru": "Макс. площадь", "ko": "면적 상한"},
	"cavity_volume_m3": {"en": "Cavity Volume", "fr": "Volume de la cavité", "de": "Hohlraumvolumen", "es": "Volumen de cavidad", "ja": "空洞容積", "pt": "Volume da cavidade", "it": "Volume della cavità", "ru": "Объём полости", "ko": "공동 부피"},
	"neck_length_m": {"en": "Neck Length", "fr": "Longueur du col", "de": "Halslänge", "es": "Longitud del cuello", "ja": "ネック長", "pt": "Comprimento do gargalo", "it": "Lunghezza del collo", "ru": "Длина горлышка", "ko": "목 길이"},
	"neck_area_min_m2": {"en": "Neck Area Min", "fr": "Section du col min", "de": "Halsfläche min", "es": "Área cuello mín.", "ja": "ネック面積下限", "pt": "Área do gargalo mín.", "it": "Area collo min", "ru": "Мин. площадь горла", "ko": "목 면적 하한"},
	"neck_area_max_m2": {"en": "Neck Area Max", "fr": "Section du col max", "de": "Halsfläche max", "es": "Área cuello máx.", "ja": "ネック面積上限", "pt": "Área do gargalo máx.", "it": "Area collo max", "ru": "Макс. площадь горла", "ko": "목 면적 상한"},
	"freq1_hz": {"en": "Frequency 1", "fr": "Fréquence 1", "de": "Frequenz 1", "es": "Frecuencia 1", "ja": "周波数1", "pt": "Frequência 1", "it": "Frequenza 1", "ru": "Частота 1", "ko": "주파수 1"},
	"freq2_hz": {"en": "Frequency 2", "fr": "Fréquence 2", "de": "Frequenz 2", "es": "Frecuencia 2", "ja": "周波数2", "pt": "Frequência 2", "it": "Frequenza 2", "ru": "Частота 2", "ko": "주파수 2"},
	"single_source_db": {"en": "Single Source dB", "fr": "Source unique dB", "de": "Einzelquelle dB", "es": "Fuente única dB", "ja": "単音源レベル", "pt": "Fonte única dB", "it": "Sorgente singola dB", "ru": "Одиночный источник дБ", "ko": "단일 음원 레벨"},
	"source_max": {"en": "Sources Max", "fr": "Sources max", "de": "Quellen max", "es": "Fuentes máx.", "ja": "最大音源数", "pt": "Fontes máx.", "it": "Sorgenti max", "ru": "Макс. источников", "ko": "최대 음원 수"},
	"humidity_percent": {"en": "Humidity", "fr": "Humidité", "de": "Feuchte", "es": "Humedad", "ja": "湿度", "pt": "Umidade", "it": "Umidità", "ru": "Влажность", "ko": "습도"},
	"time_max_s": {"en": "Time Max", "fr": "Temps max", "de": "Zeit max", "es": "Tiempo máx.", "ja": "最大時間", "pt": "Tempo máx.", "it": "Tempo max", "ru": "Макс. время", "ko": "최대 시간"},
	"strain_max": {"en": "Strain Max", "fr": "Déformation max", "de": "Dehnung max", "es": "Deformación máx.", "ja": "最大ひずみ", "pt": "Deformação máx.", "it": "Deformazione max", "ru": "Макс. деформация", "ko": "최대 변형률"},
	"inertia_m4": {"en": "Area Moment of Inertia", "fr": "Moment quadratique", "de": "Flächenträgheitsmoment", "es": "Momento de inercia", "ja": "断面二次モーメント", "pt": "Momento de inércia", "it": "Momento d'inerzia", "ru": "Момент инерции сечения", "ko": "단면 2차 모멘트"},
	"k_factor": {"en": "Length Factor", "fr": "Coefficient de longueur", "de": "Längenfaktor", "es": "Factor de longitud", "ja": "長さ係数", "pt": "Fator de comprimento", "it": "Fattore di lunghezza", "ru": "Коэффициент длины", "ko": "길이 계수"},
	"polar_inertia_m4": {"en": "Polar Inertia", "fr": "Moment polaire", "de": "Polares Trägheitsmoment", "es": "Momento polar", "ja": "極断面二次モーメント", "pt": "Momento polar", "it": "Momento polare", "ru": "Полярный момент", "ko": "극관성 모멘트"},
	"distance_to_neutral_m": {"en": "Neutral Axis Distance", "fr": "Distance axe neutre", "de": "Abstand neutrale Achse", "es": "Distancia eje neutro", "ja": "中立軸距離", "pt": "Distância ao eixo neutro", "it": "Distanza asse neutro", "ru": "Расстояние до нейтральной оси", "ko": "중립축 거리"},
	"radius_m": {"en": "Radius", "fr": "Rayon", "de": "Radius", "es": "Radio", "ja": "半径", "pt": "Raio", "it": "Raggio", "ru": "Радиус", "ko": "반지름"},
	"spring_constant": {"en": "Spring Constant", "fr": "Raideur du ressort", "de": "Federkonstante", "es": "Constante del resorte", "ja": "ばね定数", "pt": "Constante da mola", "it": "Costante elastica", "ru": "Жёсткость пружины", "ko": "용수철 상수"},
	"displacement_max_m": {"en": "Displacement Max", "fr": "Déplacement max", "de": "Verschiebung max", "es": "Desplazamiento máx.", "ja": "最大変位", "pt": "Deslocamento máx.", "it": "Spostamento max", "ru": "Макс. перемещение", "ko": "최대 변위"},
	"c_constant": {"en": "Constant C", "fr": "Constante C", "de": "Konstante C", "es": "Constante C", "ja": "材料定数C", "pt": "Constante C", "it": "Costante C", "ru": "Константа C", "ko": "재료 상수 C"},
	"m_exponent": {"en": "Exponent m", "fr": "Exposant m", "de": "Exponent m", "es": "Exponente m", "ja": "指数m", "pt": "Expoente m", "it": "Esponente m", "ru": "Показатель m", "ko": "지수 m"},
	"density1": {"en": "Density 1", "fr": "Masse volumique 1", "de": "Dichte 1", "es": "Densidad 1", "ja": "成分1密度", "pt": "Densidade 1", "it": "Densità 1", "ru": "Плотность 1", "ko": "성분1 밀도"},
	"density2": {"en": "Density 2", "fr": "Masse volumique 2", "de": "Dichte 2", "es": "Densidad 2", "ja": "成分2密度", "pt": "Densidade 2", "it": "Densità 2", "ru": "Плотность 2", "ko": "성분2 밀도"},
	"k_constant": {"en": "Strengthening k", "fr": "Coefficient k", "de": "Verfestigung k", "es": "Coef. k", "ja": "強化係数k", "pt": "Coef. k", "it": "Coeff. k", "ru": "Коэфф. упрочнения k", "ko": "강화 계수 k"},
	"grain_min_um": {"en": "Grain Min", "fr": "Grain min", "de": "Korn min", "es": "Grano mín.", "ja": "結晶粒下限", "pt": "Grão mín.", "it": "Grano min", "ru": "Мин. зерно", "ko": "결정립 하한"},
	"grain_max_um": {"en": "Grain Max", "fr": "Grain max", "de": "Korn max", "es": "Grano máx.", "ja": "結晶粒上限", "pt": "Grão máx.", "it": "Grano max", "ru": "Макс. зерно", "ko": "결정립 상한"},
	"surface_concentration": {"en": "Surface Concentration", "fr": "Concentration en surface", "de": "Oberflächenkonzentration", "es": "Concentración superficial", "ja": "表面濃度", "pt": "Concentração superficial", "it": "Concentrazione superficiale", "ru": "Поверхностная концентрация", "ko": "표면 농도"},
	"diffusivity": {"en": "Diffusivity", "fr": "Diffusivité", "de": "Diffusionskoeffizient", "es": "Difusividad", "ja": "拡散係数", "pt": "Difusividade", "it": "Diffusività", "ru": "Коэфф. диффузии", "ko": "확산 계수"},
	"time_s": {"en": "Time", "fr": "Temps", "de": "Zeit", "es": "Tiempo", "ja": "拡散時間", "pt": "Tempo", "it": "Tempo", "ru": "Время", "ko": "확산 시간"},
	"x_max_mm": {"en": "x Max", "fr": "x max", "de": "x max", "es": "x máx.", "ja": "最大位置", "pt": "x máx.", "it": "x max", "ru": "x макс.", "ko": "최대 위치"},
	"components": {"en": "Components", "fr": "Composants", "de": "Komponenten", "es": "Componentes", "ja": "成分数", "pt": "Componentes", "it": "Componenti", "ru": "Компоненты", "ko": "성분 수"},
	"phases_max": {"en": "Phases Max", "fr": "Phases max", "de": "Phasen max", "es": "Fases máx.", "ja": "最大相数", "pt": "Fases máx.", "it": "Fasi max", "ru": "Макс. фаз", "ko": "최대 상 수"},
	"alpha_composition": {"en": "α Composition", "fr": "Composition α", "de": "α-Zusammensetzung", "es": "Composición α", "ja": "α相成分", "pt": "Composição α", "it": "Composizione α", "ru": "Состав α", "ko": "α상 조성"},
	"beta_composition": {"en": "β Composition", "fr": "Composition β", "de": "β-Zusammensetzung", "es": "Composición β", "ja": "β相成分", "pt": "Composição β", "it": "Composizione β", "ru": "Состав β", "ko": "β상 조성"},
	"atoms_per_cell": {"en": "Atoms per Cell", "fr": "Atomes par maille", "de": "Atome pro Zelle", "es": "Átomos por celda", "ja": "単位胞原子数", "pt": "Átomos por célula", "it": "Atomi per cella", "ru": "Атомов на ячейку", "ko": "단위포 원자 수"},
	"cell_volume_m3": {"en": "Cell Volume", "fr": "Volume de maille", "de": "Zellvolumen", "es": "Volumen de celda", "ja": "単位胞体積", "pt": "Volume da célula", "it": "Volume della cella", "ru": "Объём ячейки", "ko": "단위포 부피"},
	"molar_mass_min": {"en": "Molar Mass Min", "fr": "Masse molaire min", "de": "Molmasse min", "es": "Masa molar mín.", "ja": "モル質量下限", "pt": "Massa molar mín.", "it": "Massa molare min", "ru": "Мин. молярная масса", "ko": "몰질량 하한"},
	"molar_mass_max": {"en": "Molar Mass Max", "fr": "Masse molaire max", "de": "Molmasse max", "es": "Masa molar máx.", "ja": "モル質量上限", "pt": "Massa molar máx.", "it": "Massa molare max", "ru": "Макс. молярная масса", "ko": "몰질량 상한"},
	"conductivity_max": {"en": "Conductivity Max", "fr": "Conductivité max", "de": "Leitfähigkeit max", "es": "Conductividad máx.", "ja": "最大熱伝導率", "pt": "Condutividade máx.", "it": "Conducibilità max", "ru": "Макс. теплопроводность", "ko": "최대 열전도율"},
	"a_constant": {"en": "Constant A", "fr": "Constante A", "de": "Konstante A", "es": "Constante A", "ja": "材料定数A", "pt": "Constante A", "it": "Costante A", "ru": "Константа A", "ko": "재료 상수 A"},
	"n_exponent": {"en": "Exponent n", "fr": "Exposant n", "de": "Exponent n", "es": "Exponente n", "ja": "応力指数n", "pt": "Expoente n", "it": "Esponente n", "ru": "Показатель n", "ko": "응력 지수 n"},
	"activation_energy_kj": {"en": "Creep Activation Energy", "fr": "Énergie d'activation fluage", "de": "Kriech-Aktivierungsenergie", "es": "Energía activación fluencia", "ja": "クリープ活性化エネルギー", "pt": "Energia ativação fluência", "it": "Energia attivazione creep", "ru": "Энергия активации ползучести", "ko": "크리프 활성화 에너지"},
	"parabolic_constant": {"en": "Parabolic Constant", "fr": "Constante parabolique", "de": "Parabelkonstante", "es": "Constante parabólica", "ja": "放物線定数", "pt": "Constante parabólica", "it": "Costante parabolica", "ru": "Параболическая константа", "ko": "포물선 상수"},
	"initial_grain_um": {"en": "Initial Grain", "fr": "Grain initial", "de": "Anfangskorn", "es": "Grano inicial", "ja": "初期結晶粒", "pt": "Grão inicial", "it": "Grano iniziale", "ru": "Начальное зерно", "ko": "초기 결정립"},
	"base_concentration": {"en": "Base Concentration", "fr": "Concentration de base", "de": "Basenkonzentration", "es": "Concentración de base", "ja": "塩基濃度", "pt": "Concentração de base", "it": "Concentrazione di base", "ru": "Концентрация основания", "ko": "염기 농도"},
	"ka": {"en": "Ka Constant", "fr": "Constante Ka", "de": "Ka-Konstante", "es": "Constante Ka", "ja": "酸解離定数Ka", "pt": "Constante Ka", "it": "Costante Ka", "ru": "Константа Ka", "ko": "산 해리상수 Ka"},
	"titrant_max_ml": {"en": "Titrant Max", "fr": "Titrant max", "de": "Titrant max", "es": "Valorante máx.", "ja": "最大滴定量", "pt": "Titulante máx.", "it": "Titolante max", "ru": "Макс. титрант", "ko": "최대 적정 부피"},
	"total_concentration": {"en": "Total Concentration", "fr": "Concentration totale", "de": "Gesamtkonzentration", "es": "Concentración total", "ja": "総濃度", "pt": "Concentração total", "it": "Concentrazione totale", "ru": "Общая концентрация", "ko": "총 농도"},
	"ksp_min": {"en": "Ksp Min", "fr": "Ksp min", "de": "Ksp min", "es": "Ksp mín.", "ja": "Ksp下限", "pt": "Ksp mín.", "it": "Ksp min", "ru": "Мин. Ksp", "ko": "Ksp 하한"},
	"ksp_max": {"en": "Ksp Max", "fr": "Ksp max", "de": "Ksp max", "es": "Ksp máx.", "ja": "Ksp上限", "pt": "Ksp máx.", "it": "Ksp max", "ru": "Макс. Ksp", "ko": "Ksp 상한"},
	"equilibrium_constant": {"en": "Equilibrium Constant", "fr": "Constante d'équilibre", "de": "Gleichgewichtskonstante", "es": "Constante de equilibrio", "ja": "平衡定数", "pt": "Constante de equilíbrio", "it": "Costante di equilibrio", "ru": "Константа равновесия", "ko": "평형 상수"},
	"b_concentration": {"en": "B Concentration", "fr": "Concentration B", "de": "B-Konzentration", "es": "Concentración B", "ja": "B濃度", "pt": "Concentração B", "it": "Concentrazione B", "ru": "Концентрация B", "ko": "B 농도"},
	"a_min": {"en": "A Min", "fr": "A min", "de": "A min", "es": "A mín.", "ja": "A下限", "pt": "A mín.", "it": "A min", "ru": "A мин.", "ko": "A 하한"},
	"a_max": {"en": "A Max", "fr": "A max", "de": "A max", "es": "A máx.", "ja": "A上限", "pt": "A máx.", "it": "A max", "ru": "A макс.", "ko": "A 상한"},
	"molar_mass": {"en": "Molar Mass", "fr": "Masse molaire", "de": "Molmasse", "es": "Masa molar", "ja": "モル質量", "pt": "Massa molar", "it": "Massa molare", "ru": "Молярная масса", "ko": "몰질량"},
	"electrons": {"en": "Electrons", "fr": "Électrons", "de": "Elektronen", "es": "Electrones", "ja": "電子数", "pt": "Elétrons", "it": "Elettroni", "ru": "Электроны", "ko": "전자 수"},
	"hours": {"en": "Hours", "fr": "Heures", "de": "Stunden", "es": "Horas", "ja": "時間", "pt": "Horas", "it": "Ore", "ru": "Часы", "ko": "시간"},
	"vmax": {"en": "Vmax", "fr": "Vmax", "de": "Vmax", "es": "Vmax", "ja": "最大速度", "pt": "Vmax", "it": "Vmax", "ru": "Vmax", "ko": "최대 속도"},
	"km": {"en": "Michaelis Km", "fr": "Km de Michaelis", "de": "Michaelis-Km", "es": "Km de Michaelis", "ja": "ミカエリス定数", "pt": "Km de Michaelis", "it": "Km di Michaelis", "ru": "Константа Михаэлиса", "ko": "미카엘리스 상수"},
	"substrate_min": {"en": "Substrate Min", "fr": "Substrat min", "de": "Substrat min", "es": "Sustrato mín.", "ja": "基質下限", "pt": "Substrato mín.", "it": "Substrato min", "ru": "Мин. субстрат", "ko": "기질 하한"},
	"substrate_max": {"en": "Substrate Max", "fr": "Substrat max", "de": "Substrat max", "es": "Sustrato máx.", "ja": "基質上限", "pt": "Substrato máx.", "it": "Substrato max", "ru": "Макс. субстрат", "ko": "기질 상한"},
	"half_life_years": {"en": "Half-Life", "fr": "Demi-vie", "de": "Halbwertszeit", "es": "Semivida", "ja": "半減期", "pt": "Meia-vida", "it": "Emivita", "ru": "Период полураспада", "ko": "반감기"},
	"initial_amount": {"en": "Initial Amount", "fr": "Quantité initiale", "de": "Anfangsmenge", "es": "Cantidad inicial", "ja": "初期量", "pt": "Quantidade inicial", "it": "Quantità iniziale", "ru": "Начальное количество", "ko": "초기량"},
	"chain_max": {"en": "Chain Max", "fr": "Chaîne max", "de": "Kette max", "es": "Cadena máx.", "ja": "最大炭素鎖", "pt": "Cadeia máx.", "it": "Catena max", "ru": "Макс. цепь", "ko": "최대 탄소 사슬"},
	"distance_min_m": {"en": "Distance Min", "fr": "Distance min", "de": "Abstand min", "es": "Distancia mín.", "ja": "距離下限", "pt": "Distância mín.", "it": "Distanza min", "ru": "Мин. расстояние", "ko": "거리 하한"},
	"distance_max_m": {"en": "Distance Max", "fr": "Distance max", "de": "Abstand max", "es": "Distancia máx.", "ja": "距離上限", "pt": "Distância máx.", "it": "Distanza max", "ru": "Макс. расстояние", "ko": "거리 상한"},
	"relative_permittivity": {"en": "Relative Permittivity", "fr": "Permittivité relative", "de": "Relative Permittivität", "es": "Permitividad relativa", "ja": "比誘電率", "pt": "Permissividade relativa", "it": "Permittività relativa", "ru": "Отн. диэлектрическая проницаемость", "ko": "비유전율"},
	"gap_min_m": {"en": "Gap Min", "fr": "Écart min", "de": "Abstand min", "es": "Separación mín.", "ja": "間隔下限", "pt": "Vão mín.", "it": "Gap min", "ru": "Мин. зазор", "ko": "간격 하한"},
	"gap_max_m": {"en": "Gap Max", "fr": "Écart max", "de": "Abstand max", "es": "Separación máx.", "ja": "間隔上限", "pt": "Vão máx.", "it": "Gap max", "ru": "Макс. зазор", "ko": "간격 상한"},
	"resistivity": {"en": "Resistivity", "fr": "Résistivité", "de": "Spezifischer Widerstand", "es": "Resistividad", "ja": "抵抗率", "pt": "Resistividade", "it": "Resistività", "ru": "Удельное сопротивление", "ko": "비저항"},
	"length_max_m": {"en": "Length Max", "fr": "Longueur max", "de": "Länge max", "es": "Longitud máx.", "ja": "最大長さ", "pt": "Comprimento máx.", "it": "Lunghezza max", "ru": "Макс. длина", "ko": "최대 길이"},
	"velocity_m_s": {"en": "Velocity", "fr": "Vitesse", "de": "Geschwindigkeit", "es": "Velocidad", "ja": "速度", "pt": "Velocidade", "it": "Velocità", "ru": "Скорость", "ko": "속도"},
	"turns_per_meter": {"en": "Turns per Meter", "fr": "Spires par mètre", "de": "Windungen pro Meter", "es": "Espiras por metro", "ja": "巻密度", "pt": "Espiras por metro", "it": "Spire al metro", "ru": "Витков на метр", "ko": "권 밀도"},
	"turns": {"en": "Turns", "fr": "Spires", "de": "Windungen", "es": "Espiras", "ja": "巻数", "pt": "Espiras", "it": "Spire", "ru": "Витки", "ko": "권수"},
	"loop_area_m2": {"en": "Loop Area", "fr": "Surface de boucle", "de": "Schleifenfläche", "es": "Área del bucle", "ja": "ループ面積", "pt": "Área do loop", "it": "Area della spira", "ru": "Площадь контура", "ko": "루프 면적"},
	"angular_velocity": {"en": "Angular Velocity", "fr": "Vitesse angulaire", "de": "Winkelgeschwindigkeit", "es": "Velocidad angular", "ja": "角速度", "pt": "Velocidade angular", "it": "Velocità angolare", "ru": "Угловая скорость", "ko": "각속도"},
	"freq_min_mhz": {"en": "Frequency Min", "fr": "Fréquence min", "de": "Frequenz min", "es": "Frecuencia mín.", "ja": "周波数下限", "pt": "Frequência mín.", "it": "Frequenza min", "ru": "Мин. частота", "ko": "주파수 하한"},
	"freq_max_mhz": {"en": "Frequency Max", "fr": "Fréquence max", "de": "Frequenz max", "es": "Frecuencia máx.", "ja": "周波数上限", "pt": "Frequência máx.", "it": "Frequenza max", "ru": "Макс. частота", "ko": "주파수 상한"},
	"epsilon_min": {"en": "εr Min", "fr": "εr min", "de": "εr min", "es": "εr mín.", "ja": "εr下限", "pt": "εr mín.", "it": "εr min", "ru": "Мин. εr", "ko": "εr 하한"},
	"epsilon_max": {"en": "εr Max", "fr": "εr max", "de": "εr max", "es": "εr máx.", "ja": "εr上限", "pt": "εr máx.", "it": "εr max", "ru": "Макс. εr", "ko": "εr 상한"},
	"magnetic_moment": {"en": "Magnetic Moment", "fr": "Moment magnétique", "de": "Magnetisches Moment", "es": "Momento magnético", "ja": "磁気モーメント", "pt": "Momento magnético", "it": "Momento magnetico", "ru": "Магнитный момент", "ko": "자기 모멘트"},
	"carrier_density": {"en": "Carrier Density", "fr": "Densité de porteurs", "de": "Ladungsträgerdichte", "es": "Densidad de portadores", "ja": "キャリア密度", "pt": "Densidade de portadores", "it": "Densità dei portatori", "ru": "Концентрация носителей", "ko": "캐리어 밀도"},
	"thickness_m": {"en": "Thickness", "fr": "Épaisseur", "de": "Dicke", "es": "Espesor", "ja": "厚さ", "pt": "Espessura", "it": "Spessore", "ru": "Толщина", "ko": "두께"},
	"n1": {"en": "n1 Incident", "fr": "n1 incident", "de": "n1 einfallend", "es": "n1 incidente", "ja": "入射媒質n1", "pt": "n1 incidente", "it": "n1 incidente", "ru": "n1 падающая", "ko": "입사 매질 n1"},
	"n2": {"en": "n2 Refracted", "fr": "n2 réfracté", "de": "n2 gebrochen", "es": "n2 refractado", "ja": "屈折媒質n2", "pt": "n2 refratado", "it": "n2 rifratto", "ru": "n2 преломлённая", "ko": "굴절 매질 n2"},
	"n2_min": {"en": "n2 Min", "fr": "n2 min", "de": "n2 min", "es": "n2 mín.", "ja": "n2下限", "pt": "n2 mín.", "it": "n2 min", "ru": "Мин. n2", "ko": "n2 하한"},
	"n2_max": {"en": "n2 Max", "fr": "n2 max", "de": "n2 max", "es": "n2 máx.", "ja": "n2上限", "pt": "n2 máx.", "it": "n2 max", "ru": "Макс. n2", "ko": "n2 상한"},
	"focal_length_cm": {"en": "Focal Length", "fr": "Distance focale", "de": "Brennweite", "es": "Distancia focal", "ja": "焦点距離", "pt": "Distância focal", "it": "Lunghezza focale", "ru": "Фокусное расстояние", "ko": "초점 거리"},
	"object_dist_min_cm": {"en": "Object Dist Min", "fr": "Distance objet min", "de": "Gegenstandsweite min", "es": "Distancia objeto mín.", "ja": "物体距離下限", "pt": "Distância objeto mín.", "it": "Distanza oggetto min", "ru": "Мин. расстояние до объекта", "ko": "물체 거리 하한"},
	"object_dist_max_cm": {"en": "Object Dist Max", "fr": "Distance objet max", "de": "Gegenstandsweite max", "es": "Distancia objeto máx.", "ja": "物体距離上限", "pt": "Distância objeto máx.", "it": "Distanza oggetto max", "ru": "Макс. расстояние до объекта", "ko": "물체 거리 상한"},
	"film_index": {"en": "Film Index", "fr": "Indice du film", "de": "Filmindex", "es": "Índice de película", "ja": "薄膜屈折率", "pt": "Índice do filme", "it": "Indice del film", "ru": "Показатель плёнки", "ko": "박막 굴절률"},
	"wavelength_nm": {"en": "Wavelength", "fr": "Longueur d'onde", "de": "Wellenlänge", "es": "Longitud de onda", "ja": "波長", "pt": "Comprimento de onda", "it": "Lunghezza d'onda", "ru": "Длина волны", "ko": "파장"},
	"thickness_max_nm": {"en": "Film Thickness Max", "fr": "Épaisseur film max", "de": "Filmdicke max", "es": "Espesor película máx.", "ja": "最大膜厚", "pt": "Espessura filme máx.", "it": "Spessore film max", "ru": "Макс. толщина плёнки", "ko": "최대 막 두께"},
	"slit_width_um": {"en": "Slit Width", "fr": "Largeur de fente", "de": "Spaltbreite", "es": "Ancho de rendija", "ja": "スリット幅", "pt": "Largura da fenda", "it": "Larghezza della fenditura", "ru": "Ширина щели", "ko": "슬릿 폭"},
	"angle_max_deg": {"en": "Angle Max", "fr": "Angle max", "de": "Winkel max", "es": "Ángulo máx.", "ja": "最大角度", "pt": "Ângulo máx.", "it": "Angolo max", "ru": "Макс. угол", "ko": "최대 각도"},
	"n_slits": {"en": "Slit Count", "fr": "Nombre de fentes", "de": "Spaltanzahl", "es": "Número de rendijas", "ja": "スリット数", "pt": "Número de fendas", "it": "Numero di fenditure", "ru": "Число щелей", "ko": "슬릿 수"},
	"spacing_um": {"en": "Grating Spacing", "fr": "Pas du réseau", "de": "Gitterkonstante", "es": "Constante de red", "ja": "格子定数", "pt": "Passo da rede", "it": "Passo del reticolo", "ru": "Период решётки", "ko": "격자 상수"},
	"slit_separation_mm": {"en": "Slit Separation", "fr": "Écart des fentes", "de": "Spaltabstand", "es": "Separación de rendijas", "ja": "二重スリット間隔", "pt": "Separação das fendas", "it": "Separazione fenditure", "ru": "Расстояние между щелями", "ko": "이중 슬릿 간격"},
	"screen_distance_m": {"en": "Screen Distance", "fr": "Distance écran", "de": "Schirmabstand", "es": "Distancia de pantalla", "ja": "スクリーン距離", "pt": "Distância da tela", "it": "Distanza dello schermo", "ru": "Расстояние до экрана", "ko": "스크린 거리"},
	"position_max_cm": {"en": "Position Max", "fr": "Position max", "de": "Position max", "es": "Posición máx.", "ja": "最大位置", "pt": "Posição máx.", "it": "Posizione max", "ru": "Макс. положение", "ko": "최대 위치"},
	"core_index": {"en": "Core Index", "fr": "Indice du cœur", "de": "Kernindex", "es": "Índice del núcleo", "ja": "コア屈折率", "pt": "Índice do núcleo", "it": "Indice del nucleo", "ru": "Показатель сердцевины", "ko": "코어 굴절률"},
	"cladding_min": {"en": "Cladding Min", "fr": "Gaine min", "de": "Mantel min", "es": "Revestimiento mín.", "ja": "クラッド下限", "pt": "Casca mín.", "it": "Mantello min", "ru": "Мин. оболочка", "ko": "클래딩 하한"},
	"cladding_max": {"en": "Cladding Max", "fr": "Gaine max", "de": "Mantel max", "es": "Revestimiento máx.", "ja": "クラッド上限", "pt": "Casca máx.", "it": "Mantello max", "ru": "Макс. оболочка", "ko": "클래딩 상한"},
	"velocity_max_km_s": {"en": "Velocity Max", "fr": "Vitesse max", "de": "Geschwindigkeit max", "es": "Velocidad máx.", "ja": "最大速度", "pt": "Velocidade máx.", "it": "Velocità max", "ru": "Макс. скорость", "ko": "최대 속도"},
	"repeats": {"en": "Repeats", "fr": "Répétitions", "de": "Wiederholungen", "es": "Repeticiones", "ja": "繰り返し回数", "pt": "Repetições", "it": "Ripetizioni", "ru": "Повторы", "ko": "반복 횟수"},
	"beta_min": {"en": "Beta Min", "fr": "Bêta min", "de": "Beta min", "es": "Beta mín.", "ja": "伝播率下限", "pt": "Beta mín.", "it": "Beta min", "ru": "Мин. бета", "ko": "전파율 하한"},
	"beta_max": {"en": "Beta Max", "fr": "Bêta max", "de": "Beta max", "es": "Beta máx.", "ja": "伝播率上限", "pt": "Beta máx.", "it": "Beta max", "ru": "Макс. бета", "ko": "전파율 상한"},
	"recovery_rate": {"en": "Recovery Rate", "fr": "Taux de récupération", "de": "Erholungsrate", "es": "Tasa de recuperación", "ja": "回復率", "pt": "Taxa de recuperação", "it": "Tasso di recupero", "ru": "Скорость восстановления", "ko": "회복률"},
	"p_in": {"en": "p In", "fr": "p interne", "de": "p innen", "es": "p interna", "ja": "コミュニティ内確率", "pt": "p interna", "it": "p interna", "ru": "p внутри", "ko": "내부 연결 확률"},
	"p_out_min": {"en": "p Out Min", "fr": "p externe min", "de": "p außen min", "es": "p externa mín.", "ja": "コミュニティ間下限", "pt": "p externa mín.", "it": "p esterna min", "ru": "Мин. p между", "ko": "외부 연결 확률 하한"},
	"p_out_max": {"en": "p Out Max", "fr": "p externe max", "de": "p außen max", "es": "p externa máx.", "ja": "コミュニティ間上限", "pt": "p externa máx.", "it": "p esterna max", "ru": "Макс. p между", "ko": "외부 연결 확률 상한"},
	"profit_x": {"en": "Profit X", "fr": "Profit X", "de": "Gewinn X", "es": "Beneficio X", "ja": "製品X利益", "pt": "Lucro X", "it": "Profitto X", "ru": "Прибыль X", "ko": "제품 X 이익"},
	"profit_y": {"en": "Profit Y", "fr": "Profit Y", "de": "Gewinn Y", "es": "Beneficio Y", "ja": "製品Y利益", "pt": "Lucro Y", "it": "Profitto Y", "ru": "Прибыль Y", "ko": "제품 Y 이익"},
	"limit_x": {"en": "Limit X", "fr": "Limite X", "de": "Limit X", "es": "Límite X", "ja": "X生産上限", "pt": "Limite X", "it": "Limite X", "ru": "Лимит X", "ko": "X 생산 상한"},
	"limit_y": {"en": "Limit Y", "fr": "Limite Y", "de": "Limit Y", "es": "Límite Y", "ja": "Y生産上限", "pt": "Limite Y", "it": "Limite Y", "ru": "Лимит Y", "ko": "Y 생산 상한"},
	"shared_min": {"en": "Shared Min", "fr": "Partagé min", "de": "Geteilt min", "es": "Compartido mín.", "ja": "共有資源下限", "pt": "Compartilhado mín.", "it": "Condiviso min", "ru": "Мин. общий", "ko": "공유 자원 하한"},
	"shared_max": {"en": "Shared Max", "fr": "Partagé max", "de": "Geteilt max", "es": "Compartido máx.", "ja": "共有資源上限", "pt": "Compartilhado máx.", "it": "Condiviso max", "ru": "Макс. общий", "ko": "공유 자원 상한"},
	"supply_min": {"en": "Supply Min", "fr": "Offre min", "de": "Angebot min", "es": "Oferta mín.", "ja": "供給下限", "pt": "Oferta mín.", "it": "Offerta min", "ru": "Мин. предложение", "ko": "공급 하한"},
	"supply_max": {"en": "Supply Max", "fr": "Offre max", "de": "Angebot max", "es": "Oferta máx.", "ja": "供給上限", "pt": "Oferta máx.", "it": "Offerta max", "ru": "Макс. предложение", "ko": "공급 상한"},
	"cost_low": {"en": "Cost Low", "fr": "Coût bas", "de": "Kosten niedrig", "es": "Coste bajo", "ja": "低コスト経路", "pt": "Custo baixo", "it": "Costo basso", "ru": "Низкая стоимость", "ko": "저비용 경로"},
	"cost_high": {"en": "Cost High", "fr": "Coût haut", "de": "Kosten hoch", "es": "Coste alto", "ja": "高コスト経路", "pt": "Custo alto", "it": "Costo alto", "ru": "Высокая стоимость", "ko": "고비용 경로"},
	"service_rate": {"en": "Service Rate μ", "fr": "Taux de service μ", "de": "Bedienrate μ", "es": "Tasa de servicio μ", "ja": "サービス率μ", "pt": "Taxa de serviço μ", "it": "Tasso di servizio μ", "ru": "Скорость обслуживания μ", "ko": "서비스율 μ"},
	"rho_min": {"en": "ρ Min", "fr": "ρ min", "de": "ρ min", "es": "ρ mín.", "ja": "ρ下限", "pt": "ρ mín.", "it": "ρ min", "ru": "ρ мин.", "ko": "ρ 하한"},
	"rho_max": {"en": "ρ Max", "fr": "ρ max", "de": "ρ max", "es": "ρ máx.", "ja": "ρ上限", "pt": "ρ máx.", "it": "ρ max", "ru": "ρ макс.", "ko": "ρ 상한"},
	"servers": {"en": "Servers", "fr": "Serveurs", "de": "Server", "es": "Servidores", "ja": "窓口数", "pt": "Servidores", "it": "Server", "ru": "Каналы", "ko": "서버 수"},
	"demand_min": {"en": "Demand Min", "fr": "Demande min", "de": "Nachfrage min", "es": "Demanda mín.", "ja": "需要下限", "pt": "Demanda mín.", "it": "Domanda min", "ru": "Мин. спрос", "ko": "수요 하한"},
	"demand_max": {"en": "Demand Max", "fr": "Demande max", "de": "Nachfrage max", "es": "Demanda máx.", "ja": "需要上限", "pt": "Demanda máx.", "it": "Domanda max", "ru": "Макс. спрос", "ko": "수요 상한"},
	"setup_cost": {"en": "Setup Cost", "fr": "Coût de commande", "de": "Bestellkosten", "es": "Coste de pedido", "ja": "発注コスト", "pt": "Custo de pedido", "it": "Costo di ordinazione", "ru": "Стоимость заказа", "ko": "주문 비용"},
	"holding_cost": {"en": "Holding Cost", "fr": "Coût de stockage", "de": "Lagerhaltungskosten", "es": "Coste de almacenamiento", "ja": "在庫維持費", "pt": "Custo de armazenagem", "it": "Costo di mantenimento", "ru": "Стоимость хранения", "ko": "재고 유지 비용"},
	"price": {"en": "Price", "fr": "Prix", "de": "Preis", "es": "Precio", "ja": "販売価格", "pt": "Preço", "it": "Prezzo", "ru": "Цена", "ko": "판매가"},
	"cost": {"en": "Cost", "fr": "Coût", "de": "Kosten", "es": "Coste", "ja": "仕入価格", "pt": "Custo", "it": "Costo", "ru": "Себестоимость", "ko": "매입가"},
	"salvage": {"en": "Salvage", "fr": "Valeur de récupération", "de": "Restwert", "es": "Valor residual", "ja": "残存価値", "pt": "Valor residual", "it": "Valore residuo", "ru": "Остаточная стоимость", "ko": "잔존 가치"},
	"mean_demand": {"en": "Mean Demand", "fr": "Demande moyenne", "de": "Mittlere Nachfrage", "es": "Demanda media", "ja": "平均需要", "pt": "Demanda média", "it": "Domanda media", "ru": "Средний спрос", "ko": "평균 수요"},
	"std_demand": {"en": "Demand Std", "fr": "Écart type demande", "de": "Nachfrage-Std", "es": "Desviación demanda", "ja": "需要標準偏差", "pt": "Desvio da demanda", "it": "Deviazione domanda", "ru": "Ст. отклонение спроса", "ko": "수요 표준편차"},
	"q_min": {"en": "Qty Min", "fr": "Qté min", "de": "Menge min", "es": "Cant. mín.", "ja": "発注量下限", "pt": "Qtd mín.", "it": "Quantità min", "ru": "Мин. количество", "ko": "주문량 하한"},
	"q_max": {"en": "Qty Max", "fr": "Qté max", "de": "Menge max", "es": "Cant. máx.", "ja": "発注量上限", "pt": "Qtd máx.", "it": "Quantità max", "ru": "Макс. количество", "ko": "주문량 상한"},
	"grid_min": {"en": "Grid Min", "fr": "Grille min", "de": "Gitter min", "es": "Cuadrícula mín.", "ja": "グリッド下限", "pt": "Grade mín.", "it": "Griglia min", "ru": "Мин. сетка", "ko": "격자 하한"},
	"grid_max": {"en": "Grid Max", "fr": "Grille max", "de": "Gitter max", "es": "Cuadrícula máx.", "ja": "グリッド上限", "pt": "Grade máx.", "it": "Griglia max", "ru": "Макс. сетка", "ko": "격자 상한"},
	"capacity_min": {"en": "Capacity Min", "fr": "Capacité min", "de": "Kapazität min", "es": "Capacidad mín.", "ja": "容量下限", "pt": "Capacidade mín.", "it": "Capacità min", "ru": "Мин. ёмкость", "ko": "용량 하한"},
	"capacity_max": {"en": "Capacity Max", "fr": "Capacité max", "de": "Kapazität max", "es": "Capacidad máx.", "ja": "容量上限", "pt": "Capacidade máx.", "it": "Capacità max", "ru": "Макс. ёмкость", "ko": "용량 상한"},
	"cities_min": {"en": "Cities Min", "fr": "Villes min", "de": "Städte min", "es": "Ciudades mín.", "ja": "都市数下限", "pt": "Cidades mín.", "it": "Città min", "ru": "Мин. городов", "ko": "도시 수 하한"},
	"cities_max": {"en": "Cities Max", "fr": "Villes max", "de": "Städte max", "es": "Ciudades máx.", "ja": "都市数上限", "pt": "Cidades máx.", "it": "Città max", "ru": "Макс. городов", "ko": "도시 수 상한"},
	"sigma_min": {"en": "Sigma Min", "fr": "Sigma min", "de": "Sigma min", "es": "Sigma mín.", "ja": "σ下限", "pt": "Sigma mín.", "it": "Sigma min", "ru": "Мин. сигма", "ko": "σ 하한"},
	"sigma_max": {"en": "Sigma Max", "fr": "Sigma max", "de": "Sigma max", "es": "Sigma máx.", "ja": "σ上限", "pt": "Sigma máx.", "it": "Sigma max", "ru": "Макс. сигма", "ko": "σ 상한"},
	"investment_cost": {"en": "Investment Cost", "fr": "Coût d'investissement", "de": "Investitionskosten", "es": "Coste de inversión", "ja": "投資コスト", "pt": "Custo de investimento", "it": "Costo di investimento", "ru": "Инвестиционные затраты", "ko": "투자 비용"},
	"success_gain": {"en": "Success Gain", "fr": "Gain de succès", "de": "Erfolgsgewinn", "es": "Ganancia de éxito", "ja": "成功利益", "pt": "Ganho de sucesso", "it": "Guadagno di successo", "ru": "Выигрыш при успехе", "ko": "성공 이익"},
	"retention": {"en": "Retention", "fr": "Rétention", "de": "Beibehaltung", "es": "Retención", "ja": "維持率", "pt": "Retenção", "it": "Ritenzione", "ru": "Удержание", "ko": "유지율"},
	"acquisition": {"en": "Acquisition", "fr": "Acquisition", "de": "Akquisition", "es": "Adquisición", "ja": "獲得率", "pt": "Aquisição", "it": "Acquisizione", "ru": "Привлечение", "ko": "획득률"},
	"window_min": {"en": "Window Min", "fr": "Fenêtre min", "de": "Fenster min", "es": "Ventana mín.", "ja": "窓下限", "pt": "Janela mín.", "it": "Finestra min", "ru": "Мин. окно", "ko": "윈도우 하한"},
	"window_max": {"en": "Window Max", "fr": "Fenêtre max", "de": "Fenster max", "es": "Ventana máx.", "ja": "窓上限", "pt": "Janela máx.", "it": "Finestra max", "ru": "Макс. окно", "ko": "윈도우 상한"},
	"payoff_a": {"en": "Payoff a", "fr": "Gain a", "de": "Auszahlung a", "es": "Pago a", "ja": "利得a", "pt": "Pagamento a", "it": "Payoff a", "ru": "Выигрыш a", "ko": "보수 a"},
	"payoff_b": {"en": "Payoff b", "fr": "Gain b", "de": "Auszahlung b", "es": "Pago b", "ja": "利得b", "pt": "Pagamento b", "it": "Payoff b", "ru": "Выигрыш b", "ko": "보수 b"},
	"param_min": {"en": "Param Min", "fr": "Param min", "de": "Parameter min", "es": "Parám. mín.", "ja": "パラメータ下限", "pt": "Parâm. mín.", "it": "Param min", "ru": "Мин. параметр", "ko": "파라미터 하한"},
	"param_max": {"en": "Param Max", "fr": "Param max", "de": "Parameter max", "es": "Parám. máx.", "ja": "パラメータ上限", "pt": "Parâm. máx.", "it": "Param max", "ru": "Макс. параметр", "ko": "파라미터 상한"},
	"rate_constant": {"en": "Rate Constant", "fr": "Constante de vitesse", "de": "Geschwindigkeitskonstante", "es": "Constante de velocidad", "ja": "速度定数", "pt": "Constante de velocidade", "it": "Costante di velocità", "ru": "Константа скорости", "ko": "속도 상수"},
	"initial_concentration": {"en": "Initial Concentration", "fr": "Concentration initiale", "de": "Anfangskonzentration", "es": "Concentración inicial", "ja": "初期濃度", "pt": "Concentração inicial", "it": "Concentrazione iniziale", "ru": "Начальная концентрация", "ko": "초기 농도"},
	"pre_exponential": {"en": "Pre-Exponential A", "fr": "Facteur pré-exponentiel A", "de": "Präexponentialfaktor A", "es": "Factor preexponencial A", "ja": "前指数因子A", "pt": "Fator pré-exponencial A", "it": "Fattore pre-esponenziale A", "ru": "Предэкспонента A", "ko": "빈도 인자 A"},
	"activation_energy": {"en": "Activation Energy", "fr": "Énergie d'activation", "de": "Aktivierungsenergie", "es": "Energía de activación", "ja": "活性化エネルギー", "pt": "Energia de ativação", "it": "Energia di attivazione", "ru": "Энергия активации", "ko": "활성화 에너지"},
	"k_reference": {"en": "Reference K", "fr": "K de référence", "de": "Referenz-K", "es": "K de referencia", "ja": "基準平衡定数", "pt": "K de referência", "it": "K di riferimento", "ru": "Опорная константа", "ko": "기준 평형상수"},
	"enthalpy_kj": {"en": "Enthalpy", "fr": "Enthalpie", "de": "Enthalpie", "es": "Entalpía", "ja": "反応エンタルピー", "pt": "Entalpia", "it": "Entalpia", "ru": "Энтальпия", "ko": "반응 엔탈피"},
	"concentration_min": {"en": "Conc. Min", "fr": "Conc. min", "de": "Konz. min", "es": "Conc. mín.", "ja": "濃度下限", "pt": "Conc. mín.", "it": "Conc. min", "ru": "Мин. концентрация", "ko": "농도 하한"},
	"concentration_max": {"en": "Conc. Max", "fr": "Conc. max", "de": "Konz. max", "es": "Conc. máx.", "ja": "濃度上限", "pt": "Conc. máx.", "it": "Conc. max", "ru": "Макс. концентрация", "ko": "농도 상한"},
	"acid_concentration": {"en": "Acid Concentration", "fr": "Concentration d'acide", "de": "Säurekonzentration", "es": "Concentración de ácido", "ja": "酸濃度", "pt": "Concentração de ácido", "it": "Concentrazione acida", "ru": "Концентрация кислоты", "ko": "산 농도"},
	"acid_volume_ml": {"en": "Acid Volume", "fr": "Volume d'acide", "de": "Säurevolumen", "es": "Volumen de ácido", "ja": "酸体積", "pt": "Volume de ácido", "it": "Volume acido", "ru": "Объём кислоты", "ko": "산 부피"},
	"species_count": {"en": "Species Count", "fr": "Nombre d'espèces", "de": "Artenzahl", "es": "Número de especies", "ja": "種数", "pt": "Número de espécies", "it": "Numero di specie", "ru": "Число видов", "ko": "종 수"},
	"competition_coefficient": {"en": "Competition Coeff.", "fr": "Coefficient de compétition", "de": "Konkurrenzkoeffizient", "es": "Coef. de competencia", "ja": "競争係数", "pt": "Coef. de competição", "it": "Coeff. di competizione", "ru": "Коэфф. конкуренции", "ko": "경쟁 계수"},
	"moles_mol": {"en": "Moles", "fr": "Moles", "de": "Mol", "es": "Moles", "ja": "モル数", "pt": "Moles", "it": "Moli", "ru": "Моли", "ko": "몰수"},
	"ratio_min": {"en": "Ratio Min", "fr": "Rapport min", "de": "Verhältnis min", "es": "Relación mín.", "ja": "圧縮比下限", "pt": "Razão mín.", "it": "Rapporto min", "ru": "Мин. отношение", "ko": "압축비 하한"},
	"ratio_max": {"en": "Ratio Max", "fr": "Rapport max", "de": "Verhältnis max", "es": "Relación máx.", "ja": "圧縮比上限", "pt": "Razão máx.", "it": "Rapporto max", "ru": "Макс. отношение", "ko": "압축비 상한"},
	"gamma_ratio": {"en": "Specific Heat Ratio", "fr": "Rapport des chaleurs massiques", "de": "Isentropenexponent", "es": "Relación de calores", "ja": "比熱比", "pt": "Razão de calores específicos", "it": "Rapporto dei calori specifici", "ru": "Показатель адиабаты", "ko": "비열비"},
	"quality_factor": {"en": "Quality Factor", "fr": "Facteur de qualité", "de": "Gütefaktor", "es": "Factor de calidad", "ja": "品質係数", "pt": "Fator de qualidade", "it": "Fattore di qualità", "ru": "Добротность", "ko": "품질 계수"},
	"conductivity": {"en": "Conductivity", "fr": "Conductivité thermique", "de": "Wärmeleitfähigkeit", "es": "Conductividad", "ja": "熱伝導率", "pt": "Condutividade", "it": "Conducibilità", "ru": "Теплопроводность", "ko": "열전도율"},
	"area_m2": {"en": "Cross-Section Area", "fr": "Section", "de": "Querschnitt", "es": "Sección", "ja": "断面積", "pt": "Seção", "it": "Sezione", "ru": "Сечение", "ko": "단면적"},
	"length_m": {"en": "Thickness", "fr": "Épaisseur", "de": "Dicke", "es": "Espesor", "ja": "壁厚", "pt": "Espessura", "it": "Spessore", "ru": "Толщина", "ko": "벽 두께"},
	"cooling_coefficient": {"en": "Cooling Coeff.", "fr": "Coefficient de refroidissement", "de": "Abkühlungskoeffizient", "es": "Coef. de enfriamiento", "ja": "冷却係数", "pt": "Coef. de resfriamento", "it": "Coeff. di raffreddamento", "ru": "Коэфф. охлаждения", "ko": "냉각 계수"},
	"emissivity": {"en": "Emissivity", "fr": "Émissivité", "de": "Emissionsgrad", "es": "Emisividad", "ja": "放射率", "pt": "Emissividade", "it": "Emissività", "ru": "Излучательная способность", "ko": "방사율"},
	"mass_kg": {"en": "Mass", "fr": "Masse", "de": "Masse", "es": "Masa", "ja": "質量", "pt": "Massa", "it": "Massa", "ru": "Масса", "ko": "질량"},
	"specific_heat": {"en": "Specific Heat", "fr": "Capacité thermique massique", "de": "Spezifische Wärme", "es": "Calor específico", "ja": "比熱容量", "pt": "Calor específico", "it": "Calore specifico", "ru": "Удельная теплоёмкость", "ko": "비열"},
	"attraction_a": {"en": "Attraction a", "fr": "Attraction a", "de": "Anziehung a", "es": "Atracción a", "ja": "引力定数a", "pt": "Atração a", "it": "Attrazione a", "ru": "Притяжение a", "ko": "인력 상수 a"},
	"volume_b": {"en": "Volume b", "fr": "Volume b", "de": "Volumen b", "es": "Volumen b", "ja": "体積定数b", "pt": "Volume b", "it": "Volume b", "ru": "Объём b", "ko": "부피 상수 b"},
	"volume_min_m3": {"en": "Volume Min", "fr": "Volume min", "de": "Volumen min", "es": "Volumen mín.", "ja": "体積下限", "pt": "Volume mín.", "it": "Volume min", "ru": "Мин. объём", "ko": "부피 하한"},
	"volume_max_m3": {"en": "Volume Max", "fr": "Volume max", "de": "Volumen max", "es": "Volumen máx.", "ja": "体積上限", "pt": "Volume máx.", "it": "Volume max", "ru": "Макс. объём", "ko": "부피 상한"},
	"expansion_coefficient": {"en": "Expansion Coeff.", "fr": "Coefficient de dilatation", "de": "Ausdehnungskoeffizient", "es": "Coef. de expansión", "ja": "膨張係数", "pt": "Coef. de expansão", "it": "Coeff. di dilatazione", "ru": "Коэфф. расширения", "ko": "팽창 계수"},
	"initial_length_m": {"en": "Initial Length", "fr": "Longueur initiale", "de": "Anfangslänge", "es": "Longitud inicial", "ja": "初期長さ", "pt": "Comprimento inicial", "it": "Lunghezza iniziale", "ru": "Начальная длина", "ko": "초기 길이"},
	"ntu_max": {"en": "NTU Max", "fr": "NTU max", "de": "NTU max", "es": "NTU máx.", "ja": "NTU上限", "pt": "NTU máx.", "it": "NTU max", "ru": "NTU макс.", "ko": "NTU 상한"},
	"insulation_conductivity": {"en": "Insulation Conductivity", "fr": "Conductivité d'isolant", "de": "Dämmleitfähigkeit", "es": "Conductividad del aislante", "ja": "断熱材熱伝導率", "pt": "Condutividade do isolante", "it": "Conducibilità dell'isolante", "ru": "Теплопроводность изоляции", "ko": "단열재 열전도율"},
	"base_resistance": {"en": "Base Resistance", "fr": "Résistance de base", "de": "Basiswiderstand", "es": "Resistencia base", "ja": "基礎熱抵抗", "pt": "Resistência base", "it": "Resistenza di base", "ru": "Базовое сопротивление", "ko": "기초 열저항"},
	"thickness_max_m": {"en": "Thickness Max", "fr": "Épaisseur max", "de": "Dicke max", "es": "Espesor máx.", "ja": "最大厚さ", "pt": "Espessura máx.", "it": "Spessore max", "ru": "Макс. толщина", "ko": "최대 두께"},
	"trials": {"en": "Trials", "fr": "Essais", "de": "Versuche", "es": "Ensayos", "ja": "試行回数", "pt": "Tentativas", "it": "Prove", "ru": "Испытания", "ko": "시행 횟수"},
	"probability": {"en": "Probability", "fr": "Probabilité", "de": "Wahrscheinlichkeit", "es": "Probabilidad", "ja": "成功確率", "pt": "Probabilidade", "it": "Probabilità", "ru": "Вероятность", "ko": "성공 확률"},
	"lambda_rate": {"en": "Rate λ", "fr": "Intensité λ", "de": "Rate λ", "es": "Tasa λ", "ja": "強度λ", "pt": "Taxa λ", "it": "Tasso λ", "ru": "Интенсивность λ", "ko": "강도 λ"},
	"k_max": {"en": "k Max", "fr": "k max", "de": "k max", "es": "k máx.", "ja": "最大k", "pt": "k máx.", "it": "k max", "ru": "k макс.", "ko": "최대 k"},
	"mean": {"en": "Mean μ", "fr": "Moyenne μ", "de": "Mittelwert μ", "es": "Media μ", "ja": "平均μ", "pt": "Média μ", "it": "Media μ", "ru": "Среднее μ", "ko": "평균 μ"},
	"std_dev": {"en": "Std Dev σ", "fr": "Écart type σ", "de": "Standardabweichung σ", "es": "Desviación σ", "ja": "標準偏差σ", "pt": "Desvio padrão σ", "it": "Deviazione standard σ", "ru": "Ст. отклонение σ", "ko": "표준편차 σ"},
	"x_min": {"en": "x Min", "fr": "x min", "de": "x min", "es": "x mín.", "ja": "x下限", "pt": "x mín.", "it": "x min", "ru": "x мин.", "ko": "x 하한"},
	"x_max": {"en": "x Max", "fr": "x max", "de": "x max", "es": "x máx.", "ja": "x上限", "pt": "x máx.", "it": "x max", "ru": "x макс.", "ko": "x 상한"},
	"n_min": {"en": "n Min", "fr": "n min", "de": "n min", "es": "n mín.", "ja": "標本数下限", "pt": "n mín.", "it": "n min", "ru": "n мин.", "ko": "표본 수 하한"},
	"n_max": {"en": "n Max", "fr": "n max", "de": "n max", "es": "n máx.", "ja": "標本数上限", "pt": "n máx.", "it": "n max", "ru": "n макс.", "ko": "표본 수 상한"},
	"population_mean": {"en": "Population Mean", "fr": "Moyenne de la population", "de": "Populationsmittel", "es": "Media poblacional", "ja": "母平均", "pt": "Média populacional", "it": "Media della popolazione", "ru": "Среднее генеральной совокупности", "ko": "모평균"},
	"z_value": {"en": "Z Value", "fr": "Valeur Z", "de": "Z-Wert", "es": "Valor Z", "ja": "Z値", "pt": "Valor Z", "it": "Valore Z", "ru": "Z-значение", "ko": "Z 값"},
	"sample_size": {"en": "Sample Size", "fr": "Taille d'échantillon", "de": "Stichprobengröße", "es": "Tamaño de muestra", "ja": "標本数", "pt": "Tamanho da amostra", "it": "Dimensione del campione", "ru": "Размер выборки", "ko": "표본 크기"},
	"significance_level": {"en": "Significance α", "fr": "Niveau de signification α", "de": "Signifikanzniveau α", "es": "Nivel de significación α", "ja": "有意水準α", "pt": "Nível de significância α", "it": "Livello di significatività α", "ru": "Уровень значимости α", "ko": "유의수준 α"},
	"effect_min": {"en": "Effect Min", "fr": "Effet min", "de": "Effekt min", "es": "Efecto mín.", "ja": "効果量下限", "pt": "Efeito mín.", "it": "Effetto min", "ru": "Мин. эффект", "ko": "효과 크기 하한"},
	"effect_max": {"en": "Effect Max", "fr": "Effet max", "de": "Effekt max", "es": "Efecto máx.", "ja": "効果量上限", "pt": "Efeito máx.", "it": "Effetto max", "ru": "Макс. эффект", "ko": "효과 크기 상한"},
	"true_slope": {"en": "True Slope", "fr": "Pente réelle", "de": "Wahrer Anstieg", "es": "Pendiente real", "ja": "真の傾き", "pt": "Inclinação real", "it": "Pendenza reale", "ru": "Истинный наклон", "ko": "실제 기울기"},
	"true_intercept": {"en": "True Intercept", "fr": "Ordonnée réelle", "de": "Wahrer Achsenabschnitt", "es": "Intercepto real", "ja": "真の切片", "pt": "Intercepto real", "it": "Intercetta reale", "ru": "Истинное пересечение", "ko": "실제 절편"},
	"noise_std": {"en": "Noise Std", "fr": "Bruit σ", "de": "Rausch-Std", "es": "Ruido σ", "ja": "ノイズ標準偏差", "pt": "Ruído σ", "it": "Rumore σ", "ru": "Шум σ", "ko": "노이즈 표준편차"},
	"data_points": {"en": "Data Points", "fr": "Points de données", "de": "Datenpunkte", "es": "Puntos de datos", "ja": "データ点数", "pt": "Pontos de dados", "it": "Punti dati", "ru": "Точки данных", "ko": "데이터 수"},
	"noise_min": {"en": "Noise Min", "fr": "Bruit min", "de": "Rauschen min", "es": "Ruido mín.", "ja": "ノイズ下限", "pt": "Ruído mín.", "it": "Rumore min", "ru": "Мин. шум", "ko": "노이즈 하한"},
	"noise_max": {"en": "Noise Max", "fr": "Bruit max", "de": "Rauschen max", "es": "Ruido máx.", "ja": "ノイズ上限", "pt": "Ruído máx.", "it": "Rumore max", "ru": "Макс. шум", "ko": "노이즈 상한"},
	"degrees_of_freedom": {"en": "Degrees of Freedom", "fr": "Degrés de liberté", "de": "Freiheitsgrade", "es": "Grados de libertad", "ja": "自由度", "pt": "Graus de liberdade", "it": "Gradi di libertà", "ru": "Степени свободы", "ko": "자유도"},
	"sensitivity": {"en": "Sensitivity", "fr": "Sensibilité", "de": "Sensitivität", "es": "Sensibilidad", "ja": "感度", "pt": "Sensibilidade", "it": "Sensibilità", "ru": "Чувствительность", "ko": "민감도"},
	"specificity": {"en": "Specificity", "fr": "Spécificité", "de": "Spezifität", "es": "Especificidad", "ja": "特異度", "pt": "Especificidade", "it": "Specificità", "ru": "Специфичность", "ko": "특이도"},
	"steps": {"en": "Steps", "fr": "Pas", "de": "Schritte", "es": "Pasos", "ja": "ステップ数", "pt": "Passos", "it": "Passi", "ru": "Шаги", "ko": "걸음 수"},
	"walkers": {"en": "Walkers", "fr": "Marcheurs", "de": "Läufer", "es": "Caminantes", "ja": "ウォーカー数", "pt": "Caminhantes", "it": "Camminatori", "ru": "Блуждающие", "ko": "워커 수"},
	"nodes": {"en": "Nodes", "fr": "Nœuds", "de": "Knoten", "es": "Nodos", "ja": "ノード数", "pt": "Nós", "it": "Nodi", "ru": "Узлы", "ko": "노드 수"},
	"neighbors": {"en": "Neighbors", "fr": "Voisins", "de": "Nachbarn", "es": "Vecinos", "ja": "隣接数", "pt": "Vizinhos", "it": "Vicini", "ru": "Соседи", "ko": "이웃 수"},
	"nodes_max": {"en": "Nodes Max", "fr": "Nœuds max", "de": "Knoten max", "es": "Nodos máx.", "ja": "最大ノード数", "pt": "Nós máx.", "it": "Nodi max", "ru": "Макс. узлов", "ko": "최대 노드 수"},
	"avg_degree": {"en": "Average Degree", "fr": "Degré moyen", "de": "Durchschnittsgrad", "es": "Grado medio", "ja": "平均次数", "pt": "Grau médio", "it": "Grado medio", "ru": "Средняя степень", "ko": "평균 차수"},
	"avg_degree_min": {"en": "Avg Degree Min", "fr": "Degré moyen min", "de": "Durchschnittsgrad min", "es": "Grado medio mín.", "ja": "平均次数下限", "pt": "Grau médio mín.", "it": "Grado medio min", "ru": "Мин. средняя степень", "ko": "평균 차수 하한"},
	"avg_degree_max": {"en": "Avg Degree Max", "fr": "Degré moyen max", "de": "Durchschnittsgrad max", "es": "Grado medio máx.", "ja": "平均次数上限", "pt": "Grau médio máx.", "it": "Grado medio max", "ru": "Макс. средняя степень", "ko": "평균 차수 상한"},
	"p_min": {"en": "p Min", "fr": "p min", "de": "p min", "es": "p mín.", "ja": "確率下限", "pt": "p mín.", "it": "p min", "ru": "p мин.", "ko": "확률 하한"},
	"p_max": {"en": "p Max", "fr": "p max", "de": "p max", "es": "p máx.", "ja": "確率上限", "pt": "p máx.", "it": "p max", "ru": "p макс.", "ko": "확률 상한"},
	"new_edges": {"en": "New Edges", "fr": "Nouvelles arêtes", "de": "Neue Kanten", "es": "Nuevas aristas", "ja": "新規エッジ数", "pt": "Novas arestas", "it": "Nuovi archi", "ru": "Новые рёбра", "ko": "새 간선 수"},
	"wind_min_m_s": {"en": "Wind Speed Min", "fr": "Vent min", "de": "Windgeschwindigkeit min", "es": "Velocidad del viento mín.", "ja": "風速下限", "pt": "Vento mín.", "it": "Velocità del vento min", "ru": "Мин. скорость ветра", "ko": "풍속 하한"},
	"wind_max_m_s": {"en": "Wind Speed Max", "fr": "Vent max", "de": "Windgeschwindigkeit max", "es": "Velocidad del viento máx.", "ja": "風速上限", "pt": "Vento máx.", "it": "Velocità del vento max", "ru": "Макс. скорость ветра", "ko": "풍속 상한"},
	"r1_ohm": {"en": "Resistor R1", "fr": "Résistance R1", "de": "Widerstand R1", "es": "Resistencia R1", "ja": "抵抗R1", "pt": "Resistor R1", "it": "Resistenza R1", "ru": "Резистор R1", "ko": "저항 R1"},
	"r2_min_ohm": {"en": "R2 Min", "fr": "R2 min", "de": "R2 min", "es": "R2 mín.", "ja": "R2下限", "pt": "R2 mín.", "it": "R2 min", "ru": "R2 мин.", "ko": "R2 하한"},
	"r2_max_ohm": {"en": "R2 Max", "fr": "R2 max", "de": "R2 max", "es": "R2 máx.", "ja": "R2上限", "pt": "R2 máx.", "it": "R2 max", "ru": "R2 макс.", "ko": "R2 상한"},
	"ideality_factor": {"en": "Ideality Factor", "fr": "Facteur d'idéalité", "de": "Idealitätsfaktor", "es": "Factor de idealidad", "ja": "理想因子", "pt": "Fator de idealidade", "it": "Fattore di idealità", "ru": "Коэфф. идеальности", "ko": "이상 계수"},
	"altitude_drop_km": {"en": "Altitude Drop", "fr": "Perte d'altitude", "de": "Höhenabnahme", "es": "Caída de altitud", "ja": "高度低下量", "pt": "Queda de altitude", "it": "Perdita di quota", "ru": "Снижение высоты", "ko": "고도 하강량"},
	"emissions_gtc_yr": {"en": "Emission Rate", "fr": "Taux d'émission", "de": "Emissionsrate", "es": "Tasa de emisión", "ja": "炭素排出率", "pt": "Taxa de emissão", "it": "Tasso di emissione", "ru": "Скорость выбросов", "ko": "탄소 배출률"},
	"air_to_surface": {"en": "Air to Surface", "fr": "Air → surface", "de": "Luft → Oberfläche", "es": "Aire → superficie", "ja": "大気→表層", "pt": "Ar → superfície", "it": "Aria → superficie", "ru": "Атмосфера → поверхность", "ko": "대기→표층"},
	"surface_to_air": {"en": "Surface to Air", "fr": "Surface → air", "de": "Oberfläche → Luft", "es": "Superficie → aire", "ja": "表層→大気", "pt": "Superfície → ar", "it": "Superficie → aria", "ru": "Поверхность → атмосфера", "ko": "표층→대기"},
	"surface_to_deep": {"en": "Surface to Deep", "fr": "Surface → profond", "de": "Oberfläche → Tiefe", "es": "Superficie → profundo", "ja": "表層→深海", "pt": "Superfície → profundo", "it": "Superficie → profondo", "ru": "Поверхность → глубина", "ko": "표층→심해"},
	"deep_to_surface": {"en": "Deep to Surface", "fr": "Profond → surface", "de": "Tiefe → Oberfläche", "es": "Profundo → superficie", "ja": "深海→表層", "pt": "Profundo → superfície", "it": "Profondo → superficie", "ru": "Глубина → поверхность", "ko": "심해→표층"},
	"years": {"en": "Years", "fr": "Années", "de": "Jahre", "es": "Años", "ja": "年数", "pt": "Anos", "it": "Anni", "ru": "Годы", "ko": "연수"},
	"solar_min": {"en": "Solar Min", "fr": "Solaire min", "de": "Solar min", "es": "Solar mín.", "ja": "太陽定数下限", "pt": "Solar mín.", "it": "Solare min", "ru": "Мин. солнечная", "ko": "태양상수 하한"},
	"solar_max": {"en": "Solar Max", "fr": "Solaire max", "de": "Solar max", "es": "Solar máx.", "ja": "太陽定数上限", "pt": "Solar máx.", "it": "Solare max", "ru": "Макс. солнечная", "ko": "태양상수 상한"},
	"ice_albedo": {"en": "Ice Albedo", "fr": "Albédo de glace", "de": "Eisalbedo", "es": "Albedo del hielo", "ja": "氷アルベド", "pt": "Albedo do gelo", "it": "Albedo del ghiaccio", "ru": "Альбедо льда", "ko": "얼음 알베도"},
	"water_albedo": {"en": "Water Albedo", "fr": "Albédo de l'eau", "de": "Wasseralbedo", "es": "Albedo del agua", "ja": "水面アルベド", "pt": "Albedo da água", "it": "Albedo dell'acqua", "ru": "Альбедо воды", "ko": "수면 알베도"},
	"population_min": {"en": "Population Min", "fr": "Population min", "de": "Population min", "es": "Población mín.", "ja": "人口下限", "pt": "População mín.", "it": "Popolazione min", "ru": "Мин. население", "ko": "인구 하한"},
	"population_max": {"en": "Population Max", "fr": "Population max", "de": "Population max", "es": "Población máx.", "ja": "人口上限", "pt": "População máx.", "it": "Popolazione max", "ru": "Макс. население", "ko": "인구 상한"},
	"intensity_coefficient": {"en": "Intensity Coeff.", "fr": "Coefficient d'intensité", "de": "Intensitätskoeffizient", "es": "Coef. de intensidad", "ja": "強度係数", "pt": "Coef. de intensidade", "it": "Coeff. di intensità", "ru": "Коэфф. интенсивности", "ko": "강도 계수"},
	"allee_threshold": {"en": "Allee Threshold", "fr": "Seuil d'Allee", "de": "Allee-Schwelle", "es": "Umbral de Allee", "ja": "アリー閾値", "pt": "Limiar de Allee", "it": "Soglia di Allee", "ru": "Порог Олли", "ko": "알리 임계값"},
	"plant_growth": {"en": "Plant Growth", "fr": "Croissance des plantes", "de": "Pflanzenwachstum", "es": "Crecimiento de plantas", "ja": "植物成長率", "pt": "Crescimento das plantas", "it": "Crescita delle piante", "ru": "Рост растений", "ko": "식물 성장률"},
	"plant_capacity": {"en": "Plant Capacity", "fr": "Capacité des plantes", "de": "Pflanzenkapazität", "es": "Capacidad de plantas", "ja": "植物容量", "pt": "Capacidade das plantas", "it": "Capacità delle piante", "ru": "Ёмкость растений", "ko": "식물 수용량"},
	"herbivore_predation": {"en": "Herbivore Predation", "fr": "Prédation herbivore", "de": "Pflanzenfresser-Prädation", "es": "Depredación herbívora", "ja": "草食捕食率", "pt": "Predação herbívora", "it": "Predazione erbivora", "ru": "Хищничество травоядных", "ko": "초식 포식률"},
	"carnivore_predation": {"en": "Carnivore Predation", "fr": "Prédation carnivore", "de": "Fleischfresser-Prädation", "es": "Depredación carnívora", "ja": "捕食者捕食率", "pt": "Predação carnívora", "it": "Predazione carnivora", "ru": "Хищничество плотоядных", "ko": "육식 포식률"},
	"herbivore_efficiency": {"en": "Herbivore Efficiency", "fr": "Efficacité herbivore", "de": "Pflanzenfresser-Effizienz", "es": "Eficiencia herbívora", "ja": "草食変換率", "pt": "Eficiência herbívora", "it": "Efficienza erbivora", "ru": "Эффективность травоядных", "ko": "초식 전환율"},
	"carnivore_efficiency": {"en": "Carnivore Efficiency", "fr": "Efficacité carnivore", "de": "Fleischfresser-Effizienz", "es": "Eficiencia carnívora", "ja": "捕食者変換率", "pt": "Eficiência carnívora", "it": "Efficienza carnivora", "ru": "Эффективность плотоядных", "ko": "육식 전환율"},
	"herbivore_death": {"en": "Herbivore Death", "fr": "Mortalité herbivore", "de": "Pflanzenfresser-Sterblichkeit", "es": "Mortalidad herbívora", "ja": "草食者死亡率", "pt": "Mortalidade herbívora", "it": "Mortalità erbivora", "ru": "Смертность травоядных", "ko": "초식자 사망률"},
	"carnivore_death": {"en": "Carnivore Death", "fr": "Mortalité carnivore", "de": "Fleischfresser-Sterblichkeit", "es": "Mortalidad carnívora", "ja": "捕食者死亡率", "pt": "Mortalidade carnívora", "it": "Mortalità carnivora", "ru": "Смертность плотоядных", "ko": "육식자 사망률"},
	"species_min": {"en": "Species Min", "fr": "Espèces min", "de": "Arten min", "es": "Especies mín.", "ja": "種数下限", "pt": "Espécies mín.", "it": "Specie min", "ru": "Мин. видов", "ko": "종 수 하한"},
	"species_max": {"en": "Species Max", "fr": "Espèces max", "de": "Arten max", "es": "Especies máx.", "ja": "種数上限", "pt": "Espécies máx.", "it": "Specie max", "ru": "Макс. видов", "ko": "종 수 상한"},
	"abundance_exponent": {"en": "Abundance Exponent", "fr": "Exposant d'abondance", "de": "Abundanzexponent", "es": "Exponente de abundancia", "ja": "豊度指数", "pt": "Expoente de abundância", "it": "Esponente di abbondanza", "ru": "Показатель обилия", "ko": "풍부도 지수"},
	"plate_speed_m_s": {"en": "Plate Speed", "fr": "Vitesse de la plaque", "de": "Plattengeschwindigkeit", "es": "Velocidad de placa", "ja": "動板速度", "pt": "Velocidade da placa", "it": "Velocità della piastra", "ru": "Скорость пластины", "ko": "이동판 속도"},
	"gap_height_m": {"en": "Gap Height", "fr": "Hauteur d'écartement", "de": "Spalthöhe", "es": "Altura de separación", "ja": "板間距離", "pt": "Altura do vão", "it": "Altezza del gap", "ru": "Зазор", "ko": "판 간격"},
	"froude_min": {"en": "Froude Min", "fr": "Froude min", "de": "Froude min", "es": "Froude mín.", "ja": "フルード数下限", "pt": "Froude mín.", "it": "Froude min", "ru": "Мин. Фруда", "ko": "프루드 수 하한"},
	"froude_max": {"en": "Froude Max", "fr": "Froude max", "de": "Froude max", "es": "Froude máx.", "ja": "フルード数上限", "pt": "Froude máx.", "it": "Froude max", "ru": "Макс. Фруда", "ko": "프루드 수 상한"},
	"permeability_min_m2": {"en": "Permeability Min", "fr": "Perméabilité min", "de": "Permeabilität min", "es": "Permeabilidad mín.", "ja": "浸透率下限", "pt": "Permeabilidade mín.", "it": "Permeabilità min", "ru": "Мин. проницаемость", "ko": "투수율 하한"},
	"permeability_max_m2": {"en": "Permeability Max", "fr": "Perméabilité max", "de": "Permeabilität max", "es": "Permeabilidad máx.", "ja": "浸透率上限", "pt": "Permeabilidade máx.", "it": "Permeabilità max", "ru": "Макс. проницаемость", "ko": "투수율 상한"},
	"cross_area_m2": {"en": "Cross-Section Area", "fr": "Section transversale", "de": "Querschnittsfläche", "es": "Área de sección", "ja": "断面積", "pt": "Área da seção", "it": "Area della sezione", "ru": "Площадь сечения", "ko": "단면적"},
	"head_difference_m": {"en": "Head Difference", "fr": "Différence de charge", "de": "Höhenunterschied", "es": "Diferencia de carga", "ja": "水頭差", "pt": "Diferença de carga", "it": "Dislivello", "ru": "Разность напоров", "ko": "수두차"},
	"wing_loading_min": {"en": "Wing Loading Min", "fr": "Charge alaire min", "de": "Flächenbelastung min", "es": "Carga alar mín.", "ja": "翼面荷重下限", "pt": "Carga alar mín.", "it": "Carico alare min", "ru": "Мин. нагрузка на крыло", "ko": "익면하중 하한"},
	"wing_loading_max": {"en": "Wing Loading Max", "fr": "Charge alaire max", "de": "Flächenbelastung max", "es": "Carga alar máx.", "ja": "翼面荷重上限", "pt": "Carga alar máx.", "it": "Carico alare max", "ru": "Макс. нагрузка на крыло", "ko": "익면하중 상한"},
	"max_lift_coefficient": {"en": "Max Lift Coeff.", "fr": "Cz max", "de": "Max. Auftriebsbeiwert", "es": "Coef. sustentación máx.", "ja": "最大揚力係数", "pt": "Coef. sustentação máx.", "it": "Coeff. portanza max", "ru": "Макс. коэфф. подъёмной", "ko": "최대 양력계수"},
	"shaft_power_w": {"en": "Shaft Power", "fr": "Puissance d'arbre", "de": "Wellenleistung", "es": "Potencia del eje", "ja": "軸出力", "pt": "Potência do eixo", "it": "Potenza all'albero", "ru": "Мощность вала", "ko": "축 출력"},
	"propeller_efficiency": {"en": "Propeller Efficiency", "fr": "Rendement d'hélice", "de": "Propellerwirkungsgrad", "es": "Eficiencia de hélice", "ja": "プロペラ効率", "pt": "Eficiência da hélice", "it": "Efficienza dell'elica", "ru": "КПД винта", "ko": "프로펠러 효율"},
	"airspeed_min_m_s": {"en": "Airspeed Min", "fr": "Vitesse min", "de": "Geschwindigkeit min", "es": "Velocidad mín.", "ja": "速度下限", "pt": "Velocidade mín.", "it": "Velocità min", "ru": "Мин. скорость", "ko": "속도 하한"},
	"airspeed_max_m_s": {"en": "Airspeed Max", "fr": "Vitesse max", "de": "Geschwindigkeit max", "es": "Velocidad máx.", "ja": "速度上限", "pt": "Velocidade máx.", "it": "Velocità max", "ru": "Макс. скорость", "ko": "속도 상한"},
	"mass_min_kg": {"en": "Mass Min", "fr": "Masse min", "de": "Masse min", "es": "Masa mín.", "ja": "質量下限", "pt": "Massa mín.", "it": "Massa min", "ru": "Мин. масса", "ko": "질량 하한"},
	"mass_max_kg": {"en": "Mass Max", "fr": "Masse max", "de": "Masse max", "es": "Masa máx.", "ja": "質量上限", "pt": "Massa máx.", "it": "Massa max", "ru": "Макс. масса", "ko": "질량 상한"},
	"canopy_area_m2": {"en": "Canopy Area", "fr": "Surface de voilure", "de": "Kappenfläche", "es": "Superficie del velamen", "ja": "傘体面積", "pt": "Área do velame", "it": "Area della vela", "ru": "Площадь купола", "ko": "낙하산 면적"},
	"pressure_max_pa": {"en": "Max Dynamic Pressure", "fr": "Pression dynamique max", "de": "Max. Staudruck", "es": "Presión dinámica máx.", "ja": "最大動圧", "pt": "Pressão dinâmica máx.", "it": "Pressione dinamica max", "ru": "Макс. скоростной напор", "ko": "최대 동압"},
	"r2_ohm": {"en": "Resistor R2", "fr": "Résistance R2", "de": "Widerstand R2", "es": "Resistencia R2", "ja": "抵抗R2", "pt": "Resistor R2", "it": "Resistenza R2", "ru": "Резистор R2", "ko": "저항 R2"},
	"r3_ohm": {"en": "Resistor R3", "fr": "Résistance R3", "de": "Widerstand R3", "es": "Resistencia R3", "ja": "抵抗R3", "pt": "Resistor R3", "it": "Resistenza R3", "ru": "Резистор R3", "ko": "저항 R3"},
	"rx_min_ohm": {"en": "Rx Min", "fr": "Rx min", "de": "Rx min", "es": "Rx mín.", "ja": "Rx下限", "pt": "Rx mín.", "it": "Rx min", "ru": "Rx мин.", "ko": "Rx 하한"},
	"rx_max_ohm": {"en": "Rx Max", "fr": "Rx max", "de": "Rx max", "es": "Rx máx.", "ja": "Rx上限", "pt": "Rx máx.", "it": "Rx max", "ru": "Rx макс.", "ko": "Rx 상한"},
	"input_resistance_ohm": {"en": "Input Resistance", "fr": "Résistance d'entrée", "de": "Eingangswiderstand", "es": "Resistencia de entrada", "ja": "入力抵抗", "pt": "Resistência de entrada", "it": "Resistenza di ingresso", "ru": "Входное сопротивление", "ko": "입력 저항"},
	"feedback_r_min_ohm": {"en": "Feedback R Min", "fr": "R rétroaction min", "de": "Rückkopplung min", "es": "R retroalim. mín.", "ja": "帰還抵抗下限", "pt": "R realim. mín.", "it": "R retroazione min", "ru": "Мин. сопротивление ОС", "ko": "피드백 저항 하한"},
	"feedback_r_max_ohm": {"en": "Feedback R Max", "fr": "R rétroaction max", "de": "Rückkopplung max", "es": "R retroalim. máx.", "ja": "帰還抵抗上限", "pt": "R realim. máx.", "it": "R retroazione max", "ru": "Макс. сопротивление ОС", "ko": "피드백 저항 상한"},
	"turns_ratio_min": {"en": "Turns Ratio Min", "fr": "Rapport de spires min", "de": "Windungsverhältnis min", "es": "Relación de espiras mín.", "ja": "巻数比下限", "pt": "Razão de espiras mín.", "it": "Rapporto spire min", "ru": "Мин. коэффициент трансформации", "ko": "권수비 하한"},
	"turns_ratio_max": {"en": "Turns Ratio Max", "fr": "Rapport de spires max", "de": "Windungsverhältnis max", "es": "Relación de espiras máx.", "ja": "巻数比上限", "pt": "Razão de espiras máx.", "it": "Rapporto spire max", "ru": "Макс. коэффициент трансформации", "ko": "권수비 상한"},
	"ck_cd_ratio": {"en": "Ck/Cd Ratio", "fr": "Rapport Ck/Cd", "de": "Ck/Cd-Verhältnis", "es": "Relación Ck/Cd", "ja": "Ck/Cd比", "pt": "Razão Ck/Cd", "it": "Rapporto Ck/Cd", "ru": "Отношение Ck/Cd", "ko": "Ck/Cd 비"},
	"ocean_depth_m": {"en": "Ocean Depth", "fr": "Profondeur océanique", "de": "Meerestiefe", "es": "Profundidad oceánica", "ja": "海洋深度", "pt": "Profundidade oceânica", "it": "Profondità oceanica", "ru": "Глубина океана", "ko": "해양 깊이"},
	"expansion_coeff": {"en": "Expansion Coeff.", "fr": "Coefficient de dilatation", "de": "Ausdehnungskoeffizient", "es": "Coef. de expansión", "ja": "熱膨張係数", "pt": "Coef. de expansão", "it": "Coeff. di dilatazione", "ru": "Коэфф. расширения", "ko": "열팽창 계수"},
	"prey_growth": {"en": "Prey Growth", "fr": "Croissance des proies", "de": "Beutewachstum", "es": "Crecimiento de presas", "ja": "被食者成長率", "pt": "Crescimento da presa", "it": "Crescita della preda", "ru": "Рост жертв", "ko": "피식자 성장률"},
	"predation": {"en": "Predation Rate", "fr": "Taux de prédation", "de": "Prädationsrate", "es": "Tasa de depredación", "ja": "捕食率", "pt": "Taxa de predação", "it": "Tasso di predazione", "ru": "Скорость хищничества", "ko": "포식률"},
	"predator_efficiency": {"en": "Predator Efficiency", "fr": "Efficacité de prédation", "de": "Räubereffizienz", "es": "Eficiencia del depredador", "ja": "捕食変換率", "pt": "Eficiência do predador", "it": "Efficienza del predatore", "ru": "Эффективность хищника", "ko": "포식 전환율"},
	"predator_death": {"en": "Predator Death", "fr": "Mortalité des prédateurs", "de": "Räubersterblichkeit", "es": "Mortalidad del depredador", "ja": "捕食者死亡率", "pt": "Mortalidade do predador", "it": "Mortalità del predatore", "ru": "Смертность хищников", "ko": "포식자 사망률"},
	"prey0": {"en": "Initial Prey", "fr": "Proies initiales", "de": "Anfangsbeute", "es": "Presas iniciales", "ja": "初期被食者", "pt": "Presa inicial", "it": "Preda iniziale", "ru": "Начальные жертвы", "ko": "초기 피식자"},
	"predator0": {"en": "Initial Predator", "fr": "Prédateurs initiaux", "de": "Anfangsräuber", "es": "Depredadores iniciales", "ja": "初期捕食者", "pt": "Predador inicial", "it": "Predatore iniziale", "ru": "Начальные хищники", "ko": "초기 포식자"},
	"r1": {"en": "Species 1 Growth", "fr": "Croissance espèce 1", "de": "Art-1-Wachstum", "es": "Crecimiento especie 1", "ja": "種1成長率", "pt": "Crescimento espécie 1", "it": "Crescita specie 1", "ru": "Рост вида 1", "ko": "종1 성장률"},
	"r2": {"en": "Species 2 Growth", "fr": "Croissance espèce 2", "de": "Art-2-Wachstum", "es": "Crecimiento especie 2", "ja": "種2成長率", "pt": "Crescimento espécie 2", "it": "Crescita specie 2", "ru": "Рост вида 2", "ko": "종2 성장률"},
	"k1": {"en": "Species 1 Capacity", "fr": "Capacité espèce 1", "de": "Art-1-Kapazität", "es": "Capacidad especie 1", "ja": "種1収容力", "pt": "Capacidade espécie 1", "it": "Capacità specie 1", "ru": "Ёмкость вида 1", "ko": "종1 수용량"},
	"k2": {"en": "Species 2 Capacity", "fr": "Capacité espèce 2", "de": "Art-2-Kapazität", "es": "Capacidad especie 2", "ja": "種2収容力", "pt": "Capacidade espécie 2", "it": "Capacità specie 2", "ru": "Ёмкость вида 2", "ko": "종2 수용량"},
	"competition_1_on_2": {"en": "Competition 1 on 2", "fr": "Compétition 1 sur 2", "de": "Konkurrenz 1 auf 2", "es": "Competencia 1 sobre 2", "ja": "種1の種2抑制", "pt": "Competição 1 sobre 2", "it": "Competizione 1 su 2", "ru": "Конкуренция 1 на 2", "ko": "종1의 종2 억제"},
	"competition_2_on_1": {"en": "Competition 2 on 1", "fr": "Compétition 2 sur 1", "de": "Konkurrenz 2 auf 1", "es": "Competencia 2 sobre 1", "ja": "種2の種1抑制", "pt": "Competição 2 sobre 1", "it": "Competizione 2 su 1", "ru": "Конкуренция 2 на 1", "ko": "종2의 종1 억제"},
	"beta": {"en": "Infection Rate β", "fr": "Taux d'infection β", "de": "Infektionsrate β", "es": "Tasa de infección β", "ja": "感染率β", "pt": "Taxa de infecção β", "it": "Tasso di infezione β", "ru": "Скорость заражения β", "ko": "감염률 β"},
	"gamma": {"en": "Recovery Rate γ", "fr": "Taux de guérison γ", "de": "Genesungsrate γ", "es": "Tasa de recuperación γ", "ja": "回復率γ", "pt": "Taxa de recuperação γ", "it": "Tasso di guarigione γ", "ru": "Скорость выздоровления γ", "ko": "회복률 γ"},
	"population": {"en": "Total Population", "fr": "Population totale", "de": "Gesamtbevölkerung", "es": "Población total", "ja": "総人口", "pt": "População total", "it": "Popolazione totale", "ru": "Общая численность", "ko": "총인구"},
	"initial_infected": {"en": "Initial Infected", "fr": "Infectés initiaux", "de": "Anfangsinfizierte", "es": "Infectados iniciales", "ja": "初期感染者", "pt": "Infectados iniciais", "it": "Infetti iniziali", "ru": "Начальные заражённые", "ko": "초기 감염자"},
	"levels": {"en": "Trophic Levels", "fr": "Niveaux trophiques", "de": "Trophieebenen", "es": "Niveles tróficos", "ja": "栄養段階数", "pt": "Níveis tróficos", "it": "Livelli trofici", "ru": "Трофические уровни", "ko": "영양 단계 수"},
	"base_energy_kj": {"en": "Base Energy", "fr": "Énergie de base", "de": "Basisenergie", "es": "Energía base", "ja": "基礎エネルギー", "pt": "Energia base", "it": "Energia di base", "ru": "Базовая энергия", "ko": "기초 에너지"},
	"transfer_efficiency": {"en": "Transfer Efficiency", "fr": "Efficacité de transfert", "de": "Übertragungseffizienz", "es": "Eficiencia de transferencia", "ja": "転送効率", "pt": "Eficiência de transferência", "it": "Efficienza di trasferimento", "ru": "Эффективность передачи", "ko": "전달 효율"},
	"density": {"en": "Fluid Density", "fr": "Masse volumique", "de": "Dichte", "es": "Densidad", "ja": "流体密度", "pt": "Densidade", "it": "Densità", "ru": "Плотность", "ko": "유체 밀도"},
	"diameter_m": {"en": "Diameter", "fr": "Diamètre", "de": "Durchmesser", "es": "Diámetro", "ja": "直径", "pt": "Diâmetro", "it": "Diametro", "ru": "Диаметр", "ko": "직경"},
	"velocity_min": {"en": "Velocity Min", "fr": "Vitesse min", "de": "Geschwindigkeit min", "es": "Velocidad mín.", "ja": "流速下限", "pt": "Velocidade mín.", "it": "Velocità min", "ru": "Мин. скорость", "ko": "유속 하한"},
	"velocity_max": {"en": "Velocity Max", "fr": "Vitesse max", "de": "Geschwindigkeit max", "es": "Velocidad máx.", "ja": "流速上限", "pt": "Velocidade máx.", "it": "Velocità max", "ru": "Макс. скорость", "ko": "유속 상한"},
	"free_stream_m_s": {"en": "Free-Stream Speed", "fr": "Vitesse d'écoulement", "de": "Anströmgeschwindigkeit", "es": "Velocidad de corriente libre", "ja": "主流速度", "pt": "Velocidade de corrente livre", "it": "Velocità del flusso", "ru": "Скорость потока", "ko": "자유류 속도"},
	"kinematic_viscosity": {"en": "Kinematic Viscosity", "fr": "Viscosité cinématique", "de": "Kinematische Viskosität", "es": "Viscosidad cinemática", "ja": "動粘性率", "pt": "Viscosidade cinemática", "it": "Viscosità cinematica", "ru": "Кинематическая вязкость", "ko": "동점성"},
	"plate_length_m": {"en": "Plate Length", "fr": "Longueur de plaque", "de": "Plattenlänge", "es": "Longitud de placa", "ja": "平板長さ", "pt": "Comprimento da placa", "it": "Lunghezza della piastra", "ru": "Длина пластины", "ko": "평판 길이"},
	"pipe_length_m": {"en": "Pipe Length", "fr": "Longueur de conduite", "de": "Rohrlänge", "es": "Longitud de tubería", "ja": "管長", "pt": "Comprimento do tubo", "it": "Lunghezza del tubo", "ru": "Длина трубы", "ko": "관 길이"},
	"roughness_m": {"en": "Roughness", "fr": "Rugosité", "de": "Rauheit", "es": "Rugosidad", "ja": "粗さ", "pt": "Rugosidade", "it": "Rugosità", "ru": "Шероховатость", "ko": "거칠기"},
	"altitude_max_km": {"en": "Altitude Max", "fr": "Altitude max", "de": "Höhe max", "es": "Altitud máx.", "ja": "最大高度", "pt": "Altitude máx.", "it": "Altitudine max", "ru": "Макс. высота", "ko": "최대 고도"},
	"true_airspeed_m_s": {"en": "True Airspeed", "fr": "Vitesse propre", "de": "Wahre Fluggeschwindigkeit", "es": "Velocidad verdadera", "ja": "真対気速度", "pt": "Velocidade verdadeira", "it": "Velocità vera", "ru": "Истинная воздушная скорость", "ko": "진대기속도"},
	"aspect_ratio": {"en": "Aspect Ratio", "fr": "Allongement", "de": "Streckung", "es": "Alargamiento", "ja": "アスペクト比", "pt": "Alongamento", "it": "Allungamento", "ru": "Удлинение крыла", "ko": "가로세로비"},
	"oswald_efficiency": {"en": "Oswald Efficiency", "fr": "Efficacité d'Oswald", "de": "Oswald-Faktor", "es": "Eficiencia de Oswald", "ja": "オズワルド効率", "pt": "Eficiência de Oswald", "it": "Efficienza di Oswald", "ru": "Коэффициент Освальда", "ko": "오스왈드 효율"},
	"cl_min": {"en": "Lift Coeff. Min", "fr": "Cz min", "de": "Auftriebsbeiwert min", "es": "Coef. sustentación mín.", "ja": "揚力係数下限", "pt": "Coef. sustentação mín.", "it": "Coeff. portanza min", "ru": "Мин. коэфф. подъёмной", "ko": "양력계수 하한"},
	"cl_max": {"en": "Lift Coeff. Max", "fr": "Cz max", "de": "Auftriebsbeiwert max", "es": "Coef. sustentación máx.", "ja": "揚力係数上限", "pt": "Coef. sustentação máx.", "it": "Coeff. portanza max", "ru": "Макс. коэфф. подъёмной", "ko": "양력계수 상한"},
	"freq_min_hz": {"en": "Frequency Min", "fr": "Fréquence min", "de": "Frequenz min", "es": "Frecuencia mín.", "ja": "周波数下限", "pt": "Frequência mín.", "it": "Frequenza min", "ru": "Мин. частота", "ko": "주파수 하한"},
	"freq_max_hz": {"en": "Frequency Max", "fr": "Fréquence max", "de": "Frequenz max", "es": "Frecuencia máx.", "ja": "周波数上限", "pt": "Frequência máx.", "it": "Frequenza max", "ru": "Макс. частота", "ko": "주파수 상한"},
	"base_evaporation": {"en": "Base Evaporation", "fr": "Évaporation de base", "de": "Basisverdunstung", "es": "Evaporación base", "ja": "基礎蒸発率", "pt": "Evaporação base", "it": "Evaporazione di base", "ru": "Базовая испаряемость", "ko": "기초 증발률"},
	"evap_rate_per_k": {"en": "Evap per Kelvin", "fr": "Évaporation par K", "de": "Verdunstung pro K", "es": "Evaporación por K", "ja": "温度上昇あたり蒸発増", "pt": "Evaporação por K", "it": "Evaporazione per K", "ru": "Испарение на К", "ko": "온도당 증발 증가"},
	"ph_reference": {"en": "Reference pH", "fr": "pH de référence", "de": "Referenz-pH", "es": "pH de referencia", "ja": "基準pH", "pt": "pH de referência", "it": "pH di riferimento", "ru": "Базовый pH", "ko": "기준 pH"},
	"ph_sensitivity": {"en": "pH Sensitivity", "fr": "Sensibilité au pH", "de": "pH-Empfindlichkeit", "es": "Sensibilidad al pH", "ja": "pH感度", "pt": "Sensibilidade ao pH", "it": "Sensibilità al pH", "ru": "Чувствительность к pH", "ko": "pH 민감도"},
	"area_min_km2": {"en": "Area Min", "fr": "Superficie min", "de": "Fläche min", "es": "Área mín.", "ja": "面積下限", "pt": "Área mín.", "it": "Area min", "ru": "Мин. площадь", "ko": "면적 하한"},
	"area_max_km2": {"en": "Area Max", "fr": "Superficie max", "de": "Fläche max", "es": "Área máx.", "ja": "面積上限", "pt": "Área máx.", "it": "Area max", "ru": "Макс. площадь", "ko": "면적 상한"},
	"constant_c": {"en": "Constant c", "fr": "Constante c", "de": "Konstante c", "es": "Constante c", "ja": "定数c", "pt": "Constante c", "it": "Costante c", "ru": "Константа c", "ko": "상수 c"},
	"exponent_z": {"en": "Exponent z", "fr": "Exposant z", "de": "Exponent z", "es": "Exponente z", "ja": "指数z", "pt": "Expoente z", "it": "Esponente z", "ru": "Показатель z", "ko": "지수 z"},
	"colonization_rate": {"en": "Colonization Rate", "fr": "Taux de colonisation", "de": "Kolonisierungsrate", "es": "Tasa de colonización", "ja": "移入率", "pt": "Taxa de colonização", "it": "Tasso di colonizzazione", "ru": "Скорость колонизации", "ko": "이입률"},
	"extinction_rate": {"en": "Extinction Rate", "fr": "Taux d'extinction", "de": "Aussterberate", "es": "Tasa de extinción", "ja": "絶滅率", "pt": "Taxa de extinção", "it": "Tasso di estinzione", "ru": "Скорость вымирания", "ko": "멸종률"},
	"initial_occupancy": {"en": "Initial Occupancy", "fr": "Occupation initiale", "de": "Anfangsbesetzung", "es": "Ocupación inicial", "ja": "初期占有", "pt": "Ocupação inicial", "it": "Occupazione iniziale", "ru": "Начальная занятость", "ko": "초기 점유율"},
	"diameter_min_mm": {"en": "Diameter Min", "fr": "Diamètre min", "de": "Durchmesser min", "es": "Diámetro mín.", "ja": "粒径下限", "pt": "Diâmetro mín.", "it": "Diametro min", "ru": "Мин. диаметр", "ko": "입경 하한"},
	"diameter_max_mm": {"en": "Diameter Max", "fr": "Diamètre max", "de": "Durchmesser max", "es": "Diámetro máx.", "ja": "粒径上限", "pt": "Diâmetro máx.", "it": "Diametro max", "ru": "Макс. диаметр", "ko": "입경 상한"},
	"particle_density": {"en": "Particle Density", "fr": "Masse volumique des particules", "de": "Partikeldichte", "es": "Densidad de partícula", "ja": "粒子密度", "pt": "Densidade da partícula", "it": "Densità della particella", "ru": "Плотность частиц", "ko": "입자 밀도"},
	"fluid_density": {"en": "Fluid Density", "fr": "Masse volumique du fluide", "de": "Fluiddichte", "es": "Densidad del fluido", "ja": "流体密度", "pt": "Densidade do fluido", "it": "Densità del fluido", "ru": "Плотность жидкости", "ko": "유체 밀도"},
	"channel_width_m": {"en": "Channel Width", "fr": "Largeur du canal", "de": "Kanalbreite", "es": "Ancho del canal", "ja": "水路幅", "pt": "Largura do canal", "it": "Larghezza del canale", "ru": "Ширина канала", "ko": "수로 폭"},
	"channel_slope": {"en": "Channel Slope", "fr": "Pente du canal", "de": "Kanalgefälle", "es": "Pendiente del canal", "ja": "水路勾配", "pt": "Declive do canal", "it": "Pendenza del canale", "ru": "Уклон канала", "ko": "수로 경사"},
	"manning_n": {"en": "Manning n", "fr": "Coefficient de Manning", "de": "Manning-Koeffizient", "es": "Coeficiente de Manning", "ja": "マニング係数", "pt": "Coeficiente de Manning", "it": "Coefficiente di Manning", "ru": "Коэффициент Маннинга", "ko": "매닝 계수"},
	"depth_max_m": {"en": "Depth Max", "fr": "Profondeur max", "de": "Tiefe max", "es": "Profundidad máx.", "ja": "最大水深", "pt": "Profundidade máx.", "it": "Profondità max", "ru": "Макс. глубина", "ko": "최대 수심"},
	"rotor_radius_m": {"en": "Rotor Radius", "fr": "Rayon du rotor", "de": "Rotorradius", "es": "Radio del rotor", "ja": "風車半径", "pt": "Raio do rotor", "it": "Raggio del rotore", "ru": "Радиус ротора", "ko": "로터 반경"},
	"power_coefficient": {"en": "Power Coefficient", "fr": "Coefficient de puissance", "de": "Leistungsbeiwert", "es": "Coeficiente de potencia", "ja": "パワー係数", "pt": "Coeficiente de potência", "it": "Coefficiente di potenza", "ru": "Коэфф. мощности", "ko": "출력 계수"},
	"altitude_km": {"en": "Orbit Altitude", "fr": "Altitude d'orbite", "de": "Bahnhöhe", "es": "Altitud orbital", "ja": "軌道高度", "pt": "Altitude orbital", "it": "Altitudine orbitale", "ru": "Высота орбиты", "ko": "궤도 고도"},
	"inclination_deg": {"en": "Orbit Inclination", "fr": "Inclinaison d'orbite", "de": "Bahnneigung", "es": "Inclinación orbital", "ja": "軌道傾斜角", "pt": "Inclinação orbital", "it": "Inclinazione orbitale", "ru": "Наклонение орбиты", "ko": "궤도 경사각"},
	"duration_days": {"en": "Duration", "fr": "Durée", "de": "Dauer", "es": "Duración", "ja": "シミュレーション期間", "pt": "Duração", "it": "Durata", "ru": "Длительность", "ko": "시뮬레이션 기간"},
	"epoch": {"en": "Epoch", "fr": "Époque", "de": "Epoche", "es": "Época", "ja": "エポック", "pt": "Época", "it": "Epoca", "ru": "Эпоха", "ko": "에포크"},
	"f107": {"en": "F10.7 Solar Flux", "fr": "Flux solaire F10.7", "de": "F10.7-Sonnenfluss", "es": "Flujo solar F10.7", "ja": "F10.7太陽電波フラックス", "pt": "Fluxo solar F10.7", "it": "Flusso solare F10.7", "ru": "Поток F10.7", "ko": "F10.7 태양전파 플럭스"},
	"f107a": {"en": "F10.7 81-day Mean", "fr": "Moyenne 81 j F10.7", "de": "F10.7-81-Tage-Mittel", "es": "Media 81 días F10.7", "ja": "F10.7 81日平均", "pt": "Média 81 dias F10.7", "it": "Media 81 giorni F10.7", "ru": "Среднее F10.7 за 81 день", "ko": "F10.7 81일 평균"},
	"ap": {"en": "Ap Index", "fr": "Indice Ap", "de": "Ap-Index", "es": "Índice Ap", "ja": "Ap指数", "pt": "Índice Ap", "it": "Indice Ap", "ru": "Ap-индекс", "ko": "Ap 지수"},
	"drag_coefficient": {"en": "Drag Coefficient", "fr": "Coefficient de traînée", "de": "Widerstandsbeiwert", "es": "Coeficiente de arrastre", "ja": "抗力係数", "pt": "Coeficiente de arrasto", "it": "Coefficiente di resistenza", "ru": "Коэфф. сопротивления", "ko": "항력 계수"},
	"area_to_mass": {"en": "Area-to-Mass Ratio", "fr": "Rapport surface/masse", "de": "Fläche-zu-Masse", "es": "Relación área/masa", "ja": "面積質量比", "pt": "Razão área/massa", "it": "Rapporto area/massa", "ru": "Отношение площади к массе", "ko": "면적-질량비"},
	"solar_constant": {"en": "Solar Constant", "fr": "Constante solaire", "de": "Solarkonstante", "es": "Constante solar", "ja": "太陽定数", "pt": "Constante solar", "it": "Costante solare", "ru": "Солнечная постоянная", "ko": "태양상수"},
	"albedo_min": {"en": "Albedo Min", "fr": "Albédo min", "de": "Albedo min", "es": "Albedo mín.", "ja": "アルベド下限", "pt": "Albedo mín.", "it": "Albedo min", "ru": "Мин. альбедо", "ko": "알베도 하한"},
	"albedo_max": {"en": "Albedo Max", "fr": "Albédo max", "de": "Albedo max", "es": "Albedo máx.", "ja": "アルベド上限", "pt": "Albedo máx.", "it": "Albedo max", "ru": "Макс. альбедо", "ko": "알베도 상한"},
	"greenhouse_forcing": {"en": "Greenhouse Forcing", "fr": "Forçage de serre", "de": "Treibhausantrieb", "es": "Forzamiento invernadero", "ja": "温室強制力", "pt": "Forçamento de efeito estufa", "it": "Forzante serra", "ru": "Парниковое воздействие", "ko": "온실 강제력"},
	"growth_rate": {"en": "Growth Rate", "fr": "Taux de croissance", "de": "Wachstumsrate", "es": "Tasa de crecimiento", "ja": "成長率", "pt": "Taxa de crescimento", "it": "Tasso di crescita", "ru": "Скорость роста", "ko": "성장률"},
	"carrying_capacity": {"en": "Carrying Capacity", "fr": "Capacité limite", "de": "Kapazitätsgrenze", "es": "Capacidad de carga", "ja": "環境収容力", "pt": "Capacidade de suporte", "it": "Capacità portante", "ru": "Ёмкость среды", "ko": "환경 수용력"},
	"initial_population": {"en": "Initial Population", "fr": "Population initiale", "de": "Anfangspopulation", "es": "Población inicial", "ja": "初期個体数", "pt": "População inicial", "it": "Popolazione iniziale", "ru": "Начальная популяция", "ko": "초기 개체수"},
	"days": {"en": "Days", "fr": "Jours", "de": "Tage", "es": "Días", "ja": "日数", "pt": "Dias", "it": "Giorni", "ru": "Дни", "ko": "일수"},
	"pressure_drop": {"en": "Pressure Drop", "fr": "Perte de pression", "de": "Druckabfall", "es": "Caída de presión", "ja": "圧力降下", "pt": "Queda de pressão", "it": "Caduta di pressione", "ru": "Падение давления", "ko": "압력 강하"},
	"pipe_length": {"en": "Pipe Length", "fr": "Longueur de conduite", "de": "Rohrlänge", "es": "Longitud de tubería", "ja": "管長", "pt": "Comprimento do tubo", "it": "Lunghezza del tubo", "ru": "Длина трубы", "ko": "관 길이"},
	"viscosity": {"en": "Viscosity", "fr": "Viscosité", "de": "Viskosität", "es": "Viscosidad", "ja": "粘性率", "pt": "Viscosidade", "it": "Viscosità", "ru": "Вязкость", "ko": "점성"},
	"diameter_min": {"en": "Diameter Min", "fr": "Diamètre min", "de": "Durchmesser min", "es": "Diámetro mín.", "ja": "管径下限", "pt": "Diâmetro mín.", "it": "Diametro min", "ru": "Мин. диаметр", "ko": "관경 하한"},
	"diameter_max": {"en": "Diameter Max", "fr": "Diamètre max", "de": "Durchmesser max", "es": "Diámetro máx.", "ja": "管径上限", "pt": "Diâmetro máx.", "it": "Diametro max", "ru": "Макс. диаметр", "ko": "관경 상한"},
	"air_density": {"en": "Air Density", "fr": "Masse volumique de l'air", "de": "Luftdichte", "es": "Densidad del aire", "ja": "空気密度", "pt": "Densidade do ar", "it": "Densità dell'aria", "ru": "Плотность воздуха", "ko": "공기 밀도"},
	"airspeed": {"en": "Airspeed", "fr": "Vitesse air", "de": "Fluggeschwindigkeit", "es": "Velocidad del aire", "ja": "対気速度", "pt": "Velocidade do ar", "it": "Velocità dell'aria", "ru": "Воздушная скорость", "ko": "대기속도"},
	"wing_area": {"en": "Wing Area", "fr": "Surface alaire", "de": "Flügelfläche", "es": "Superficie alar", "ja": "翼面積", "pt": "Área da asa", "it": "Superficie alare", "ru": "Площадь крыла", "ko": "날개 면적"},
	"lift_slope": {"en": "Lift Slope", "fr": "Pente de portance", "de": "Auftriebsanstieg", "es": "Pendiente de sustentación", "ja": "揚力傾斜", "pt": "Inclinação da sustentação", "it": "Pendenza della portanza", "ru": "Наклон подъёмной силы", "ko": "양력 기울기"},
	"zero_lift_cd": {"en": "Zero-Lift Drag Coeff.", "fr": "Cx à portance nulle", "de": "Nullauftriebswiderstand", "es": "Coef. arrastre sustentación nula", "ja": "零揚力抗力係数", "pt": "Coef. arrasto sustentação nula", "it": "Coeff. resistenza a portanza nulla", "ru": "Коэфф. при нулевой подъёмной", "ko": "영양력 항력계수"},
	"resistance": {"en": "Resistance", "fr": "Résistance", "de": "Widerstand", "es": "Resistencia", "ja": "抵抗", "pt": "Resistência", "it": "Resistenza", "ru": "Сопротивление", "ko": "저항"},
	"capacitance": {"en": "Capacitance", "fr": "Capacité", "de": "Kapazität", "es": "Capacitancia", "ja": "静電容量", "pt": "Capacitância", "it": "Capacità", "ru": "Ёмкость", "ko": "정전용량"},
	"initial_voltage": {"en": "Initial Voltage", "fr": "Tension initiale", "de": "Anfangsspannung", "es": "Tensión inicial", "ja": "初期電圧", "pt": "Tensão inicial", "it": "Tensione iniziale", "ru": "Начальное напряжение", "ko": "초기 전압"},
	"duration_s": {"en": "Duration", "fr": "Durée", "de": "Dauer", "es": "Duración", "ja": "シミュレーション時間", "pt": "Duração", "it": "Durata", "ru": "Длительность", "ko": "기간"},
	"start_altitude_km": {"en": "Start Altitude", "fr": "Altitude de départ", "de": "Starthöhe", "es": "Altitud inicial", "ja": "初期軌道高度", "pt": "Altitude inicial", "it": "Altitudine iniziale", "ru": "Начальная высота", "ko": "초기 궤도 고도"},
	"target_alt_min_km": {"en": "Target Alt Min", "fr": "Altitude cible min", "de": "Zielhöhe min", "es": "Alt. objetivo mín.", "ja": "目標高度下限", "pt": "Alt. alvo mín.", "it": "Alt. target min", "ru": "Мин. целевая высота", "ko": "목표 고도 하한"},
	"target_alt_max_km": {"en": "Target Alt Max", "fr": "Altitude cible max", "de": "Zielhöhe max", "es": "Alt. objetivo máx.", "ja": "目標高度上限", "pt": "Alt. alvo máx.", "it": "Alt. target max", "ru": "Макс. целевая высота", "ko": "목표 고도 상한"},
	"specific_impulse_s": {"en": "Specific Impulse", "fr": "Impulsion spécifique", "de": "Spezifischer Impuls", "es": "Impulso específico", "ja": "比推力", "pt": "Impulso específico", "it": "Impulso specifico", "ru": "Удельный импульс", "ko": "비추력"},
	"mass_ratio_min": {"en": "Mass Ratio Min", "fr": "Rapport de masse min", "de": "Massenverhältnis min", "es": "Relación de masa mín.", "ja": "質量比下限", "pt": "Razão de massa mín.", "it": "Rapporto di massa min", "ru": "Мин. отношение масс", "ko": "질량비 하한"},
	"mass_ratio_max": {"en": "Mass Ratio Max", "fr": "Rapport de masse max", "de": "Massenverhältnis max", "es": "Relación de masa máx.", "ja": "質量比上限", "pt": "Razão de massa máx.", "it": "Rapporto di massa max", "ru": "Макс. отношение масс", "ko": "질량비 상한"},
	"velocity_km_s": {"en": "Reentry Velocity", "fr": "Vitesse de rentrée", "de": "Wiedereintrittsgeschwindigkeit", "es": "Velocidad de reentrada", "ja": "再突入速度", "pt": "Velocidade de reentrada", "it": "Velocità di rientro", "ru": "Скорость входа", "ko": "재진입 속도"},
	"nose_radius_m": {"en": "Nose Radius", "fr": "Rayon du nez", "de": "Nasenradius", "es": "Radio del morro", "ja": "ノーズ半径", "pt": "Raio do nariz", "it": "Raggio del muso", "ru": "Радиус носа", "ko": "노즈 반경"},
	"alt_min_km": {"en": "Altitude Min", "fr": "Altitude min", "de": "Höhe min", "es": "Altitud mín.", "ja": "高度下限", "pt": "Altitude mín.", "it": "Altitudine min", "ru": "Мин. высота", "ko": "고도 하한"},
	"alt_max_km": {"en": "Altitude Max", "fr": "Altitude max", "de": "Höhe max", "es": "Altitud máx.", "ja": "高度上限", "pt": "Altitude máx.", "it": "Altitudine max", "ru": "Макс. высота", "ko": "고도 상한"},
	"co2_min_ppm": {"en": "CO2 Min", "fr": "CO2 min", "de": "CO2 min", "es": "CO2 mín.", "ja": "CO2下限", "pt": "CO2 mín.", "it": "CO2 min", "ru": "CO2 мин.", "ko": "CO2 하한"},
	"co2_max_ppm": {"en": "CO2 Max", "fr": "CO2 max", "de": "CO2 max", "es": "CO2 máx.", "ja": "CO2上限", "pt": "CO2 máx.", "it": "CO2 max", "ru": "CO2 макс.", "ko": "CO2 상한"},
	"cloud_albedo": {"en": "Cloud Albedo", "fr": "Albédo des nuages", "de": "Wolkenalbedo", "es": "Albedo de nubes", "ja": "雲アルベド", "pt": "Albedo de nuvens", "it": "Albedo delle nubi", "ru": "Альбедо облаков", "ko": "구름 알베도"},
	"ground_albedo": {"en": "Ground Albedo", "fr": "Albédo du sol", "de": "Bodenalbedo", "es": "Albedo del suelo", "ja": "地表面アルベド", "pt": "Albedo do solo", "it": "Albedo del suolo", "ru": "Альбедо поверхности", "ko": "지표 알베도"},
	"coupling": {"en": "Coupling", "fr": "Couplage", "de": "Kopplung", "es": "Acoplamiento", "ja": "結合", "pt": "Acoplamento", "it": "Accoppiamento", "ru": "Связь", "ko": "결합"},
	"feedback": {"en": "Feedback", "fr": "Rétroaction", "de": "Rückkopplung", "es": "Retroalimentación", "ja": "フィードバック", "pt": "Retroação", "it": "Retroazione", "ru": "Обратная связь", "ko": "피드백"},
	"damping": {"en": "Damping", "fr": "Amortissement", "de": "Dämpfung", "es": "Amortiguamiento", "ja": "減衰", "pt": "Amortecimento", "it": "Smorzamento", "ru": "Затухание", "ko": "감쇠"},
	"months": {"en": "Months", "fr": "Mois", "de": "Monate", "es": "Meses", "ja": "月数", "pt": "Meses", "it": "Mesi", "ru": "Месяцы", "ko": "개월 수"},
	"relative_humidity": {"en": "Relative Humidity", "fr": "Humidité relative", "de": "Relative Feuchte", "es": "Humedad relativa", "ja": "相対湿度", "pt": "Umidade relativa", "it": "Umidità relativa", "ru": "Отн. влажность", "ko": "상대습도"}
}

func _parameter_label(key: String) -> String:
	var pm: Dictionary = PARAM_NAMES.get(key, {})
	if not pm.is_empty():
		var pv: String = str(pm.get(LANG, ""))
		if pv != "":
			return pv
	var names := {
		"altitude_km": "轨道高度", "inclination_deg": "轨道倾角", "duration_days": "仿真时长", "epoch": "仿真历元",
		"f107": "F10.7 太阳射电通量", "f107a": "F10.7 81 日均值", "ap": "Ap 地磁指数",
		"drag_coefficient": "阻力系数", "area_to_mass": "面积质比",
		"solar_constant": "太阳常数", "albedo_min": "反照率下限", "albedo_max": "反照率上限", "greenhouse_forcing": "温室强迫",
		"growth_rate": "增长率", "carrying_capacity": "环境容纳量", "initial_population": "初始种群", "days": "仿真天数",
		"pressure_drop": "压降", "pipe_length": "管道长度", "viscosity": "动力黏度", "diameter_min": "管径下限", "diameter_max": "管径上限",
		"air_density": "空气密度", "airspeed": "来流速度", "wing_area": "机翼面积", "lift_slope": "升力线斜率", "zero_lift_cd": "零升阻力系数",
		"resistance": "电阻", "capacitance": "电容", "initial_voltage": "初始电压", "duration_s": "仿真时长",
		"start_altitude_km": "起始轨道高度", "target_alt_min_km": "目标高度下限", "target_alt_max_km": "目标高度上限",
		"specific_impulse_s": "比冲", "mass_ratio_min": "质量比下限", "mass_ratio_max": "质量比上限",
		"velocity_km_s": "再入速度", "nose_radius_m": "头部半径", "alt_min_km": "高度下限", "alt_max_km": "高度上限",
		"co2_min_ppm": "CO2 下限", "co2_max_ppm": "CO2 上限", "climate_sensitivity_K": "气候敏感度",
		"cloud_albedo": "云反照率", "ground_albedo": "地表反照率",
		"coupling": "海气耦合", "feedback": "负反馈", "damping": "阻尼", "months": "仿真月数",
		"sst_min_C": "海温下限", "sst_max_C": "海温上限", "relative_humidity": "相对湿度", "outflow_temp_K": "流出层温度", "ck_cd_ratio": "Ck/Cd 比值",
		"warming_max_K": "最大温升", "ocean_depth_m": "海洋深度", "expansion_coeff": "热膨胀系数",
		"prey_growth": "猎物增长率", "predation": "捕食率", "predator_efficiency": "捕食转化率", "predator_death": "捕食者死亡率",
		"prey0": "初始猎物", "predator0": "初始捕食者",
		"r1": "物种1增长率", "r2": "物种2增长率", "k1": "物种1容纳量", "k2": "物种2容纳量",
		"competition_1_on_2": "物种1对2抑制", "competition_2_on_1": "物种2对1抑制",
		"beta": "感染率 β", "gamma": "康复率 γ", "population": "总人口", "initial_infected": "初始感染",
		"levels": "营养级数", "base_energy_kj": "基础能量", "transfer_efficiency": "传递效率",
		"density": "流体密度", "diameter_m": "直径", "velocity_min": "流速下限", "velocity_max": "流速上限",
		"free_stream_m_s": "来流速度", "kinematic_viscosity": "运动黏度", "plate_length_m": "平板长度",
		"pipe_length_m": "管道长度", "roughness_m": "粗糙度",
		"altitude_max_km": "最大高度", "true_airspeed_m_s": "真空速",
		"aspect_ratio": "展弦比", "oswald_efficiency": "奥斯瓦尔德效率",
		"cl_min": "升力系数下限", "cl_max": "升力系数上限",
		"inductance_H": "电感", "capacitance_F": "电容", "freq_min_hz": "频率下限", "freq_max_hz": "频率上限",
		"base_evaporation": "基础蒸发率", "evap_rate_per_k": "每升温蒸发增幅",
		"ph_reference": "基准 pH", "ph_sensitivity": "pH 敏感度",
		"area_min_km2": "面积下限", "area_max_km2": "面积上限", "constant_c": "常数 c", "exponent_z": "指数 z",
		"colonization_rate": "迁入率", "extinction_rate": "灭绝率", "initial_occupancy": "初始占据率",
		"diameter_min_mm": "粒径下限", "diameter_max_mm": "粒径上限", "particle_density": "颗粒密度", "fluid_density": "流体密度",
		"channel_width_m": "渠道宽度", "channel_slope": "渠道坡度", "manning_n": "曼宁系数", "depth_max_m": "最大水深",
		"rotor_radius_m": "风轮半径", "power_coefficient": "功率系数", "wind_min_m_s": "风速下限", "wind_max_m_s": "风速上限",
		"input_voltage_V": "输入电压", "r1_ohm": "电阻 R1", "r2_min_ohm": "R2 下限", "r2_max_ohm": "R2 上限",
		"saturation_current_A": "饱和电流", "ideality_factor": "理想因子", "temperature_C": "温度", "voltage_min_V": "电压下限", "voltage_max_V": "电压上限",
		"altitude_drop_km": "高度下降量",
		"emissions_gtc_yr": "碳排放速率", "air_to_surface": "大气→表层", "surface_to_air": "表层→大气",
		"surface_to_deep": "表层→深海", "deep_to_surface": "深海→表层", "years": "仿真年数",
		"solar_min": "太阳常数下限", "solar_max": "太阳常数上限", "ice_albedo": "冰反照率", "water_albedo": "水面反照率",
		"transition_temp_K": "相变温度", "transition_width_K": "相变宽度",
		"population_min": "人口下限", "population_max": "人口上限", "intensity_coefficient": "强度系数",
		"allee_threshold": "阿利阈值",
		"plant_growth": "植物增长率", "plant_capacity": "植物容量", "herbivore_predation": "食草捕食率",
		"carnivore_predation": "捕食者捕食率", "herbivore_efficiency": "食草转化率", "carnivore_efficiency": "捕食者转化率",
		"herbivore_death": "食草者死亡率", "carnivore_death": "捕食者死亡率",
		"species_min": "物种数下限", "species_max": "物种数上限", "abundance_exponent": "丰度指数",
		"plate_speed_m_s": "动板速度", "gap_height_m": "板间距",
		"froude_min": "弗劳德数下限", "froude_max": "弗劳德数上限",
		"permeability_min_m2": "渗透率下限", "permeability_max_m2": "渗透率上限", "cross_area_m2": "截面积", "head_difference_m": "水头差",
		"wing_loading_min": "翼载下限", "wing_loading_max": "翼载上限", "max_lift_coefficient": "最大升力系数",
		"shaft_power_w": "轴功率", "propeller_efficiency": "螺旋桨效率", "airspeed_min_m_s": "速度下限", "airspeed_max_m_s": "速度上限",
		"mass_min_kg": "质量下限", "mass_max_kg": "质量上限", "canopy_area_m2": "伞衣面积",
		"pressure_max_pa": "最大动压",
		"r2_ohm": "电阻 R2", "r3_ohm": "电阻 R3", "rx_min_ohm": "Rx 下限", "rx_max_ohm": "Rx 上限",
		"input_resistance_ohm": "输入电阻", "feedback_r_min_ohm": "反馈电阻下限", "feedback_r_max_ohm": "反馈电阻上限",
		"primary_voltage_V": "初级电压", "turns_ratio_min": "匝比下限", "turns_ratio_max": "匝比上限",
		"species_count": "物种数", "competition_coefficient": "竞争系数",
		"moles_mol": "摩尔数", "temperature_K": "温度", "volume_min_L": "体积下限", "volume_max_L": "体积上限",
		"hot_temp_K": "热源温度", "cold_min_K": "冷源温度下限", "cold_max_K": "冷源温度上限",
		"ratio_min": "压缩比下限", "ratio_max": "压缩比上限", "gamma_ratio": "比热比",
		"condenser_temp_K": "冷凝温度", "boiler_min_K": "锅炉温度下限", "boiler_max_K": "锅炉温度上限", "quality_factor": "品质系数",
		"conductivity": "导热系数", "area_m2": "截面积", "length_m": "壁厚", "temp_diff_max_K": "最大温差",
		"ambient_temp_C": "环境温度", "initial_temp_C": "初始温度", "cooling_coefficient": "冷却系数",
		"emissivity": "发射率", "temp_min_K": "温度下限", "temp_max_K": "温度上限",
		"mass_kg": "质量", "specific_heat": "比热容", "initial_temp_K": "初始温度", "final_temp_max_K": "终温上限",
		"temp_min_C": "温度下限", "temp_max_C": "温度上限",
		"initial_pressure_Pa": "初始压强", "initial_volume_L": "初始体积", "final_volume_min_L": "末态体积下限", "final_volume_max_L": "末态体积上限",
		"attraction_a": "引力常数 a", "volume_b": "体积常数 b", "volume_min_m3": "体积下限", "volume_max_m3": "体积上限",
		"expansion_coefficient": "膨胀系数", "initial_length_m": "初始长度",
		"ntu_max": "NTU 上限",
		"environment_temp_K": "环境温度", "cold_temp_K": "冷源温度", "hot_min_K": "热源温度下限", "hot_max_K": "热源温度上限",
		"insulation_conductivity": "保温导热系数", "base_resistance": "基础热阻", "thickness_max_m": "最大厚度",
		"trials": "试验次数", "probability": "成功概率", "lambda_rate": "强度 λ", "k_max": "最大 k",
		"mean": "均值 μ", "std_dev": "标准差 σ", "x_min": "x 下限", "x_max": "x 上限",
		"n_min": "样本量下限", "n_max": "样本量上限", "population_mean": "总体均值",
		"z_value": "Z 值", "sample_size": "样本量", "significance_level": "显著性水平 α",
		"effect_min": "效应量下限", "effect_max": "效应量上限",
		"true_slope": "真实斜率", "true_intercept": "真实截距", "noise_std": "噪声标准差", "data_points": "数据点数",
		"noise_min": "噪声下限", "noise_max": "噪声上限",
		"degrees_of_freedom": "自由度", "sensitivity": "灵敏度", "specificity": "特异度",
		"steps": "步数", "walkers": "游走条数",
		"nodes": "节点数", "neighbors": "邻居数", "nodes_max": "最大节点数",
		"avg_degree": "平均度", "avg_degree_min": "平均度下限", "avg_degree_max": "平均度上限",
		"p_min": "概率下限", "p_max": "概率上限", "new_edges": "新节点连边数",
		"repeats": "重复次数", "beta_min": "传播率下限", "beta_max": "传播率上限", "recovery_rate": "恢复率",
		"p_in": "社团内连边概率", "p_out_min": "社团间概率下限", "p_out_max": "社团间概率上限",
		"profit_x": "产品 X 利润", "profit_y": "产品 Y 利润", "limit_x": "X 产能上限", "limit_y": "Y 产能上限",
		"shared_min": "共享资源下限", "shared_max": "共享资源上限",
		"supply_min": "供给下限", "supply_max": "供给上限", "cost_low": "低成本路线", "cost_high": "高成本路线",
		"service_rate": "服务率 μ", "rho_min": "ρ 下限", "rho_max": "ρ 上限", "servers": "服务台数",
		"demand_min": "需求下限", "demand_max": "需求上限", "setup_cost": "订货成本", "holding_cost": "持有成本",
		"price": "售价", "cost": "进价", "salvage": "残值", "mean_demand": "平均需求", "std_demand": "需求标准差",
		"q_min": "订货量下限", "q_max": "订货量上限", "grid_min": "网格下限", "grid_max": "网格上限",
		"capacity_min": "容量下限", "capacity_max": "容量上限", "cities_min": "城市数下限", "cities_max": "城市数上限",
		"sigma_min": "σ 下限", "sigma_max": "σ 上限", "investment_cost": "投资成本", "success_gain": "成功收益",
		"retention": "留存率", "acquisition": "唤醒率",
		"window_min": "窗口下限", "window_max": "窗口上限",
		"payoff_a": "收益 a", "payoff_b": "收益 b", "param_min": "参数下限", "param_max": "参数上限",
		"rate_constant": "速率常数", "initial_concentration": "初始浓度",
		"pre_exponential": "指前因子 A", "activation_energy": "活化能",
		"k_reference": "参考平衡常数", "enthalpy_kj": "反应焓变", "reference_temp_K": "参考温度",
		"concentration_min": "浓度下限", "concentration_max": "浓度上限",
		"acid_concentration": "酸浓度", "acid_volume_ml": "酸体积", "base_concentration": "碱浓度", "ka": "酸解离常数 Ka", "titrant_max_ml": "最大滴定体积",
		"total_concentration": "总浓度", "ksp_min": "Ksp 下限", "ksp_max": "Ksp 上限",
		"total_pressure_kPa": "总压", "equilibrium_constant": "平衡常数", "b_concentration": "B 浓度", "a_min": "A 下限", "a_max": "A 上限",
		"molar_mass": "摩尔质量", "current_A": "电流", "electrons": "电子数", "hours": "时间",
		"standard_potential_V": "标准电势",
		"vmax": "最大速率", "km": "米氏常数", "substrate_min": "底物下限", "substrate_max": "底物上限",
		"half_life_years": "半衰期", "initial_amount": "初始量", "chain_max": "最大碳链",
		"charge1_C": "电荷 1", "charge2_C": "电荷 2", "charge_C": "电荷量", "distance_min_m": "距离下限", "distance_max_m": "距离上限",
		"relative_permittivity": "相对介电常数", "gap_min_m": "间距下限", "gap_max_m": "间距上限",
		"resistivity": "电阻率", "length_max_m": "最大长度",
		"velocity_m_s": "速度", "magnetic_field_T": "磁场", "turns_per_meter": "匝密度", "current_max_A": "最大电流",
		"turns": "匝数", "loop_area_m2": "回路面积", "angular_velocity": "角速度",
		"freq_min_mhz": "频率下限", "freq_max_mhz": "频率上限", "epsilon_min": "εr 下限", "epsilon_max": "εr 上限",
		"magnetic_moment": "磁矩", "carrier_density": "载流子密度", "thickness_m": "厚度", "b_max_T": "最大磁场",
		"n1": "入射介质 n1", "n2": "折射介质 n2", "n2_min": "n2 下限", "n2_max": "n2 上限",
		"focal_length_cm": "焦距", "object_dist_min_cm": "物距下限", "object_dist_max_cm": "物距上限",
		"film_index": "薄膜折射率", "wavelength_nm": "波长", "thickness_max_nm": "最大膜厚",
		"slit_width_um": "缝宽", "angle_max_deg": "最大角度", "n_slits": "狭缝数", "spacing_um": "光栅常数",
		"slit_separation_mm": "双缝间距", "screen_distance_m": "屏幕距离", "position_max_cm": "最大位置",
		"core_index": "纤芯折射率", "cladding_min": "包层下限", "cladding_max": "包层上限",
		"velocity_max_km_s": "最大速度", "wavelength_min_nm": "波长下限", "wavelength_max_nm": "波长上限",
		"finesse_coefficient": "精细度系数",
		"source_freq_hz": "声源频率", "velocity_min_m_s": "速度下限", "velocity_max_m_s": "速度上限",
		"sound_power_level_db": "声功率级", "harmonic_max": "最大谐波", "tension_N": "张力",
		"linear_density": "线密度", "length_min_m": "长度下限",
		"power_W": "声源功率", "density_min": "密度下限", "density_max": "密度上限", "speed_m_s": "声速",
		"room_volume_m3": "房间容积", "absorption_coefficient": "吸声系数", "area_min_m2": "面积下限", "area_max_m2": "面积上限",
		"cavity_volume_m3": "腔体容积", "neck_length_m": "颈口长度", "neck_area_min_m2": "颈面积下限", "neck_area_max_m2": "颈面积上限",
		"freq1_hz": "频率 1", "freq2_hz": "频率 2", "single_source_db": "单声源声级", "source_max": "最大声源数",
		"humidity_percent": "湿度", "time_max_s": "最大时间",
		"youngs_modulus_GPa": "杨氏模量", "strain_max": "最大应变", "load_max_kN": "最大载荷",
		"inertia_m4": "截面惯性矩", "distributed_load_N_m": "均布载荷", "k_factor": "长度系数",
		"shear_max_kN": "最大剪力", "polar_inertia_m4": "极惯性矩", "shear_modulus_GPa": "剪切模量", "torque_max_kNm": "最大扭矩",
		"distance_to_neutral_m": "到中性轴距离", "moment_max_kNm": "最大弯矩",
		"sigma_x_MPa": "σx", "sigma_y_MPa": "σy", "tau_xy_MPa": "τxy",
		"radius_m": "半径", "pressure_max_MPa": "最大内压",
		"spring_constant": "弹簧刚度", "displacement_max_m": "最大位移",
		"c_constant": "材料常数 C", "m_exponent": "指数 m", "stress_min_MPa": "应力下限", "stress_max_MPa": "应力上限",
		"sigma1_MPa": "主应力 σ1", "sigma2_min_MPa": "σ2 下限", "sigma2_max_MPa": "σ2 上限", "yield_strength_MPa": "屈服强度",
		"density1": "组分1密度", "density2": "组分2密度",
		"matrix_modulus_GPa": "基体模量", "fiber_modulus_GPa": "纤维模量",
		"sigma0_MPa": "晶内阻力", "k_constant": "强化系数 k", "grain_min_um": "晶粒下限", "grain_max_um": "晶粒上限",
		"surface_concentration": "表面浓度", "diffusivity": "扩散系数", "time_s": "扩散时间", "x_max_mm": "最大位置",
		"components": "组分数", "phases_max": "最大相数",
		"alpha_composition": "α 相成分", "beta_composition": "β 相成分",
		"atoms_per_cell": "晶胞原子数", "cell_volume_m3": "晶胞体积", "molar_mass_min": "摩尔质量下限", "molar_mass_max": "摩尔质量上限",
		"conductivity_max": "最大导热系数",
		"a_constant": "材料常数 A", "n_exponent": "应力指数 n", "activation_energy_kj": "蠕变活化能",
		"upper_shelf_J": "上平台能量", "lower_shelf_J": "下平台能量", "transition_temp_C": "转变温度", "transition_width_C": "转变宽度",
		"parabolic_constant": "抛物线常数", "bandgap_eV": "带隙",
		"initial_grain_um": "初始晶粒", "growth_constant": "长大常数",
		"gain": "增益 K", "time_constant": "时间常数", "seconds": "时间",
		"natural_freq": "固有频率", "damping_ratio": "阻尼比", "zeta_min": "ζ 下限", "zeta_max": "ζ 上限",
		"kp": "比例 Kp", "ki": "积分 Ki", "kd": "微分 Kd", "plant_tau": "对象时间常数", "plant_gain": "对象增益",
		"pole_a": "极点 a", "gain_max": "最大增益", "w_min": "频率下限", "w_max": "频率上限",
		"gain_min": "增益下限", "alpha_min": "α 下限", "alpha_max": "α 上限",
		"x1_initial": "初始 x1", "x2_initial": "初始 x2", "a11": "a11", "a12": "a12", "a21": "a21", "a22": "a22",
		"q_weight": "权重 Q", "r_weight": "权重 R",
		"observer_gain": "观测器增益", "true_state": "真实状态", "estimated_state": "初始估计",
		"actuator_limit": "执行器限幅",
		"amplitude": "振幅", "freq_hz": "频率", "phase_deg": "相位", "harmonics": "谐波数",
		"carrier_hz": "载波频率", "message_hz": "消息频率", "modulation_index": "调制指数",
		"sampling_rate_hz": "采样率", "signal_min_hz": "信号频率下限", "signal_max_hz": "信号频率上限",
		"cutoff_hz": "截止频率", "order": "阶数", "pulse_width": "脉冲宽度",
		"delay_samples": "延迟点数", "window_size": "窗口大小",
		"bits_max": "最大位数",
		"work_function_eV": "逸出功", "length_nm": "阱宽",
		"dp_min": "Δp 下限", "dp_max": "Δp 上限", "level_max": "最大能级",
		"particle_energy_eV": "粒子能量", "barrier_height_eV": "势垒高度", "width_max_nm": "最大宽度",
		"angular_freq": "角频率", "initial_position": "初始位置", "initial_width": "初始宽度",
		"rabi_frequency": "拉比频率", "chemical_potential_eV": "化学势", "energy_min_eV": "能量下限", "energy_max_eV": "能量上限",
		"magnetic_field_max_T": "最大磁场",
		"population_i": "地人口", "population_j": "地人口", "gravity_constant": "引力常数",
		"distance_min_km": "距离下限", "distance_max_km": "距离上限",
		"wage_gap_max": "最大工资差", "elasticity": "弹性系数", "base_rate": "基础迁移率",
		"urbanization_max": "城市化上限", "rate": "增长率", "midpoint_year": "拐点年份",
		"migration_rate": "迁移率", "rural_initial": "初始农村人口", "urban_initial": "初始城市人口",
		"flow_constant": "流动系数", "decay_coefficient": "衰减系数",
		"initial_rate": "初始迁移率", "network_effect": "网络效应",
		"emigration_max": "最大移民率", "steepness": "陡峭度",
		"crisis_min": "危机下限", "crisis_max": "危机上限", "origin_population": "来源地人口",
		"gdp_min": "GDP 下限", "gdp_max": "GDP 上限", "coefficient": "系数", "intercept": "截距",
		"initial_diaspora": "初始侨民", "years_abroad_max": "最长在外年数",
		"rise_min_cm": "海平面上升下限", "rise_max_cm": "海平面上升上限", "coastal_population": "沿海人口",
		"assimilation_rate": "融入速率",
		"temptation_min": "背叛诱惑下限", "temptation_max": "背叛诱惑上限", "temptation": "背叛诱惑", "reward": "合作收益",
		"punishment": "互相背叛收益",
		"swerve_payoff_min": "示弱收益下限", "swerve_payoff_max": "示弱收益上限", "crash_payoff": "撞车收益", "win_payoff": "获胜收益",
		"risk_min": "风险下限", "risk_max": "风险上限", "stag_payoff": "猎鹿收益", "hare_payoff": "抓兔收益",
		"threshold_min": "接受阈值下限", "threshold_max": "接受阈值上限", "total_amount": "总金额",
		"altruism_min": "利他下限", "altruism_max": "利他上限",
		"multiplier_min": "倍率下限", "multiplier_max": "倍率上限", "group_size": "群体规模",
		"rounds": "轮数", "sucker": "被骗收益",
		"benefit": "合作收益", "cooperation_cost": "合作成本", "initial_cooperators": "初始合作者比例", "time": "时间",
		"resource_value": "资源价值", "cost_min": "成本下限", "cost_max": "成本上限",
		"coordination_threshold": "协调阈值", "initial_a": "初始 A 占比",
		"private_value": "私人估价", "bidders_min": "竞拍者下限", "bidders_max": "竞拍者上限",
		"high_productivity": "高能力产出", "low_productivity": "低能力产出", "cost_low_min": "低成本下限", "cost_low_max": "低成本上限",
		"demand_intercept": "需求截距", "demand_slope": "需求斜率", "supply_intercept": "供给截距", "supply_slope": "供给斜率",
		"price_max": "价格上限", "base_quantity": "基础数量", "initial_price": "初始价格", "periods": "期数",
		"savings_rate": "储蓄率", "capital_share": "资本份额", "depreciation": "折旧率", "initial_capital": "初始资本",
		"mpc_min": "MPC 下限", "mpc_max": "MPC 上限", "gov_spending": "政府支出",
		"autonomous_spending": "自主支出", "multiplier": "乘数", "interest_sensitivity": "利率敏感度", "rate_max": "最大利率",
		"expected_inflation": "预期通胀", "natural_unemployment": "自然失业率", "unemployment_min": "失业率下限", "unemployment_max": "失业率上限",
		"okun_coefficient": "奥肯系数", "gdp_gap_min": "GDP缺口下限", "gdp_gap_max": "GDP缺口上限",
		"income": "收入", "alpha": "偏好参数 α", "price_x_min": "X价格下限", "price_x_max": "X价格上限", "price_y": "Y 价格",
		"utility_level": "效用水平", "gini_param": "基尼参数",
		"principal": "本金", "annual_rate": "年利率",
		"annual_cash_flow": "年现金流", "initial_investment": "初始投资", "rate_min": "利率下限",
		"fixed_cost": "固定成本", "variable_coefficient": "变动成本系数", "quantity_max": "最大产量",
		"elasticity_min": "弹性下限", "elasticity_max": "弹性上限",
		"damage_min": "损害下限", "damage_max": "损害上限",
		"foreign_price": "国外价格", "domestic_min": "国内下限", "domestic_max": "国内上限",
		"confidence_bound": "置信边界", "innovator_rate": "创新者系数", "imitator_rate": "模仿者系数",
		"group_max": "最大群体", "conformity_max": "最大从众率", "tolerance": "容忍度",
		"exponent": "指数", "group_min": "群体下限", "participation_cost": "参与成本",
		"spread_rate": "传播率", "initial_aware": "初始知晓比例",
		"mobility_rate": "流动率", "generations": "代数",
		"severity_min": "严厉度下限", "severity_max": "严厉度上限", "base_crime_rate": "基础犯罪率",
		"income_min": "收入下限", "income_max": "收入上限", "saturation": "饱和值",
		"rural_household": "农村家庭人口", "urban_household": "城市家庭人口",
		"free_speed_kmh": "自由流速度", "jam_density": "阻塞密度", "free_speed_m_s": "自由流速度",
		"acceleration": "加速度", "deceleration": "减速度", "max_flow": "最大流量", "critical_density": "临界密度",
		"arrival_rate": "到达率", "capacity": "通行能力",
		"trip_rate": "出行率", "trip_rate_min": "出行率下限", "trip_rate_max": "出行率上限",
		"time_diff_min": "时间差下限", "time_diff_max": "时间差上限",
		"headway_max_min": "最大发车间隔", "area_km2": "区域面积",
		"speed_min_kmh": "速度下限", "speed_max_kmh": "速度上限", "power_exponent": "幂指数",
		"flow_min": "流量下限", "flow_max": "流量上限",
		"density_min_km2": "密度下限", "density_max_km2": "密度上限", "fixed_route_cost": "固定线路成本",
		"strike_price": "行权价", "risk_free_rate": "无风险利率", "volatility": "波动率", "maturity_years": "期限",
		"spot_min": "股价下限", "spot_max": "股价上限", "premium": "权利金", "spot_price": "股票价格", "steps_max": "最大步数",
		"return1": "资产1收益率", "return2": "资产2收益率", "std1": "资产1波动", "std2": "资产2波动", "correlation": "相关系数",
		"market_return": "市场收益率",
		"face_value": "面值", "coupon_rate": "票息率", "yield_min": "收益率下限", "yield_max": "收益率上限",
		"current_yield": "当前收益率", "yield_change_max": "最大收益率变动",
		"payment": "年支付额", "portfolio_value": "组合价值", "confidence_min": "置信度下限", "confidence_max": "置信度上限",
		"drift": "漂移率",
		"notional": "名义本金", "fixed_rate": "固定利率", "float_min": "浮动利率下限", "float_max": "浮动利率上限",
		"dividend": "股利", "required_return": "要求回报率", "growth_min": "增长率下限", "growth_max": "增长率上限",
		"default_prob_min": "违约概率下限", "default_prob_max": "违约概率上限",
		"a_value": "a 值", "b_value": "b 值", "magnitude_min": "震级下限", "magnitude_max": "震级上限",
		"bulk_modulus_GPa": "体积模量", "age_max_myr": "最大洋壳年龄",
		"surface_temp_C": "地表温度", "gradient_C_km": "地温梯度", "depth_max_km": "最大深度",
		"pumping_rate": "抽水速率", "transmissivity": "导水系数",
		"rainfall_factor": "降雨因子", "erodibility": "可蚀性因子", "slope_factor_min": "坡度因子下限", "slope_factor_max": "坡度因子上限", "cover_factor": "植被覆盖因子",
		"sea_level_temp_C": "海平面温度", "lapse_rate": "直减率",
		"runoff_coefficient": "径流系数", "rainfall_intensity": "降雨强度",
		"equilibrium_altitude_m": "平衡线海拔", "balance_gradient": "平衡梯度", "altitude_min_m": "海拔下限", "altitude_max_m": "海拔上限",
		"total_rebound_m": "总回弹量", "relaxation_time_yr": "弛豫时间",
		"rainfall_min_mm": "降雨量下限", "rainfall_max_mm": "降雨量上限", "infiltration_coefficient": "入渗系数",
		"thickness_min_m": "厚度下限",
		"central_mass": "中心天体质量", "radius_min_au": "半径下限", "radius_max_au": "半径上限",
		"semi_major_au": "半长轴",
		"absolute_magnitude": "绝对星等", "distance_min_pc": "距离下限", "distance_max_pc": "距离上限",
		"parallax_min": "视差下限", "parallax_max": "视差上限",
		"mass_min_solar": "质量下限", "mass_max_solar": "质量上限",
		"hubble_constant": "哈勃常数", "distance_max_mpc": "最大距离",
		"years_gyr": "宇宙年龄",
		"planet_radius_km": "行星半径", "density_ratio_min": "密度比下限", "density_ratio_max": "密度比上限",
		"inner_period_days": "内行星周期", "outer_min_days": "外行星周期下限", "outer_max_days": "外行星周期上限",
		"luminosity_min": "光度下限", "luminosity_max": "光度上限",
		"planet_mass_min": "行星质量下限", "planet_mass_max": "行星质量上限", "star_mass": "恒星质量",
		"orbital_period_days": "轨道周期",
		"peak_luminosity": "峰值光度", "decay_rate": "衰减率",
		"loss_aversion": "损失厌恶系数", "outcome_min": "结果下限", "outcome_max": "结果上限",
		"weight_gamma": "加权参数 γ", "lambda_min": "λ 下限", "lambda_max": "λ 上限", "gain_amount": "收益金额",
		"discount_rate": "折扣率", "delay_max_days": "最大延迟",
		"stimulus_min": "刺激下限", "stimulus_max": "刺激上限",
		"memory_strength": "记忆强度", "learning_rate": "学习率", "asymptote": "渐近水平",
		"d_prime": "辨别力 d'", "anchor_min": "锚点下限", "anchor_max": "锚点上限", "true_value": "真实值", "anchor_weight": "锚定权重",
		"load_max": "最大负荷", "actual_min": "实际风险下限", "actual_max": "实际风险上限",
		"gain_frame_share": "收益框架选择率", "loss_frame_share": "损失框架选择率",
		"interference_max": "最大干扰", "base_reaction_time": "基础反应时",
		"list_max": "最大列表长度", "transmission_rate": "传染率", "initial_positive": "初始积极比例",
	}
	if _zh_param.is_empty():
		for k in names:
			_zh_param[str(names[k])] = k
	if _zh_param.is_empty():
		for k in names:
			_zh_param[str(names[k])] = k
	var zh_label: String = str(names.get(key, key))
	var xd: Dictionary = EXTRA_LABELS.get(zh_label, {})
	var xv: String = str(xd.get(LANG, ""))
	if xv != "":
		return xv
	return zh_label

func _set_parameter(value: float, model_id: String, key: String) -> void:
	if not _loading_params:
		var hist: Dictionary = param_history.get(model_id, {})
		var stack: Array = hist.get("stack", [])
		var pos: int = int(hist.get("pos", 0))
		if stack.is_empty():
			stack.append((model_parameters.get(model_id, {}) as Dictionary).duplicate(true))
			pos = 0
		model_parameters[model_id][key] = value
		while stack.size() > pos + 1:
			stack.pop_back()
		stack.append((model_parameters[model_id] as Dictionary).duplicate(true))
		param_history[model_id] = {"stack": stack, "pos": pos + 1}
	else:
		model_parameters[model_id][key] = value

# ============ 运行仿真 ============
func _run_simulation() -> void:
	if active_models.is_empty():
		_show_service_error(_t("add_model_tip"))
		return
	var payload_workflow: Array = active_models.duplicate()
	var chain_members: Array[String] = []
	for m in payload_workflow:
		if m == "gmat_orbit" or m == "nrlmsis" or m == "drag":
			chain_members.append(str(m))
	var chain_ok := chain_members.size() == 3
	var standalone_ok: bool = chain_members.size() == 0 and payload_workflow.size() >= 1
	if not chain_ok and not standalone_ok:
		result_label.text = _t("combo_unsupported")
		return
	if chain_ok:
		payload_workflow = ["gmat_orbit", "nrlmsis", "drag"]
	var label_map := _build_label_map()
	var payload := {"workflow": payload_workflow, "parameters": model_parameters, "lang": LANG, "label_map": label_map}
	if not await _ensure_service():
		_show_service_error("仿真服务未启动，自动拉起失败。请手动运行 start_service.bat。")
		return
	result_label.text = _t("running_status")
	var err := http.request(SERVICE_URL + "/run", ["Content-Type: application/json"], HTTPClient.METHOD_POST, JSON.stringify(payload))
	if err != OK:
		_show_service_error("请求发送失败，请重试。")

func _ensure_service() -> bool:
	for attempt in range(3):
		var ok := await _health_ok()
		if ok:
			return true
		if attempt == 0:
			var exe_dir := OS.get_executable_path().get_base_dir()
			var svc_exe := exe_dir + "/SimulationService.exe"
			if FileAccess.file_exists(svc_exe):
				OS.create_process(svc_exe, PackedStringArray())
			else:
				OS.create_process(PYTHON_PATH, PackedStringArray([SERVICE_SCRIPT]))
		await get_tree().create_timer(3.0).timeout
	return false

func _health_ok() -> bool:
	var req := HTTPRequest.new()
	req.timeout = 3.0
	add_child(req)
	var state := {"done": false, "ok": false}
	req.request_completed.connect(func(result: int, code: int, _h: PackedStringArray, _b: PackedByteArray):
		state["ok"] = result == HTTPRequest.RESULT_SUCCESS and code == 200
		state["done"] = true)
	req.request(SERVICE_URL + "/health")
	for i in range(40):
		if bool(state["done"]):
			break
		await get_tree().process_frame
	req.queue_free()
	return bool(state["ok"])

func _on_request_completed(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	if result != HTTPRequest.RESULT_SUCCESS:
		_show_service_error("仿真服务离线或请求超时。")
		return
	var data = JSON.parse_string(body.get_string_from_utf8())
	if code != 200 or not data is Dictionary or data.get("status") != "ok":
		result_label.text = _t("run_fail") + (str(data.get("error", "未知错误")) if data is Dictionary else "服务返回无效数据")
		return
	_apply_result(data)

func _show_service_error(message: String) -> void:
	result_label.text = _t("service_down") + message

func _apply_result(data: Dictionary) -> void:
	var points: Array = data.get("points", [])
	var series: Array = data.get("series", [])
	var x_label: String = str(data.get("x_label", ""))
	var mode := _t("mode_mock") if data.get("mock", false) else _t("mode_solver")
	var lines: Array[String] = []
	lines.append("%s | %d | %s%s" % [mode, points.size(), _t("x_axis_prefix"), x_label])
	for s in series:
		var info: Dictionary = s
		var key: String = str(info["key"])
		var label: String = str(info["label"])
		var vals: Array[float] = []
		for p in points:
			vals.append(float(p.get(key, 0.0)))
		if vals.size() > 0:
			lines.append("%s：" % label + (_t("stats_max_min") % [_num_text(vals.max()), _num_text(vals.min())]))
	result_label.text = "\n".join(lines)
	result_plot.set_meta("points", points)
	result_plot.set_meta("series", series)
	result_plot.set_meta("x_label", x_label)
	result_plot.set_meta("is_mock", data.get("mock", false))
	result_plot.set_meta("panels", data.get("panels", []))
	if data.has("panels") and (data["panels"] as Array).size() > 0:
		var total := 16.0
		for panel in data["panels"]:
			total += 34.0 + float((panel["series"] as Array).size()) * 122.0 + 20.0
		result_plot.custom_minimum_size.y = total + 16.0
	else:
		result_plot.custom_minimum_size.y = 60.0 + maxf(380.0, float(series.size()) * 122.0 + 50.0)
	result_plot.queue_redraw()
	if concl_explain != null and data.has("conclusion"):
		var concl: Dictionary = data["conclusion"]
		var extra_text := ""
		if data.has("couplings") and (data["couplings"] as Array).size() > 0:
			extra_text = "\n" + _t("coupling_report")
			for c in data["couplings"]:
				extra_text += "\n  · " + str(c.get("name", "")) + "：" + str(c.get("desc", "")) + "（" + _t("param_adjusted") + str(c.get("final_delta", 0.0)) + "）"
		concl_explain.text = _localize_conclusion(str(concl.get("explanation", ""))) + extra_text
		var uses: Array = concl.get("uses", [])
		_last_uses = uses
		if uses.size() > 0:
			concl_use.text = _t("use_prefix") + "、".join(uses)
		else:
			concl_use.text = ""
		concl_explain.visible = true
		concl_use.visible = true
		if concl_header != null:
			concl_header.visible = true

# ============ 曲线绘制 ============
func _rebuild_result_lines() -> void:
	if result_plot == null or not result_plot.has_meta("points"):
		return
	var points: Array = result_plot.get_meta("points", [])
	var series: Array = result_plot.get_meta("series", [])
	var x_label: String = str(result_plot.get_meta("x_label", ""))
	var mock: bool = bool(result_plot.get_meta("is_mock", false))
	var mode := _t("mode_mock") if mock else _t("mode_solver")
	var lines: Array[String] = []
	lines.append("%s | %d | %s%s" % [mode, points.size(), _t("x_axis_prefix"), x_label])
	for s in series:
		var key: String = str(s.get("key", ""))
		var label: String = _localize_conclusion(str(s.get("label", "")))
		var vals: Array[float] = []
		for p in points:
			vals.append(float(p.get(key, 0.0)))
		if vals.size() > 0:
			lines.append("%s：" % label + (_t("stats_max_min") % [_num_text(vals.max()), _num_text(vals.min())]))
	result_label.text = "\n".join(lines)
func _update_plot_hover() -> void:
	if result_plot == null or not result_plot.is_visible_in_tree():
		return
	var gp: Rect2 = result_plot.get_global_rect()
	if gp.has_point(result_plot.get_global_mouse_position()):
		var local := result_plot.get_local_mouse_position()
		if not plot_hover or local.distance_to(plot_mouse) > 0.5:
			plot_mouse = local
			plot_hover = true
			result_plot.queue_redraw()
	else:
		if plot_hover:
			plot_hover = false
			result_plot.queue_redraw()

func _on_plot_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		plot_mouse = event.position
		plot_hover = true
		if plot_dragging:
			var span: float = plot_view_end - plot_view_start
			if plot_inner_w > 10.0 and span > 0.0:
				var shift: float = -(event.position.x - plot_drag_x) / plot_inner_w * span
				plot_drag_x = event.position.x
				plot_view_start = clampf(plot_view_start + shift, 0.0, 1.0 - span)
				plot_view_end = plot_view_start + span
		result_plot.queue_redraw()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
			if event.double_click:
				plot_view_start = 0.0
				plot_view_end = 1.0
				plot_dragging = false
				result_plot.queue_redraw()
			else:
				plot_dragging = true
				plot_drag_x = event.position.x
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_LEFT and not event.pressed:
			plot_dragging = false
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_plot_zoom(0.8, event.position)
			get_viewport().set_input_as_handled()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_plot_zoom(1.25, event.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouse:
		plot_hover = true

func _plot_zoom(factor: float, at: Vector2) -> void:
	if plot_inner_w <= 10.0:
		return
	var anchor: float = clampf((at.x - plot_inner_x) / plot_inner_w, 0.0, 1.0)
	var span: float = plot_view_end - plot_view_start
	var new_span: float = clampf(span * factor, 0.02, 1.0)
	var center: float = plot_view_start + span * anchor
	plot_view_start = clampf(center - new_span * anchor, 0.0, 1.0 - new_span)
	plot_view_end = plot_view_start + new_span
	result_plot.queue_redraw()

func _draw_curves(plot: Control) -> void:
	plot_bands.clear()
	plot_inner_x = 50.0
	plot_inner_w = maxf(400.0, plot.size.x - 70.0)
	var panels: Array = plot.get_meta("panels", [])
	if panels.size() > 0:
		var y := 16.0
		for panel in panels:
			var pts: Array = panel["points"]
			var srs: Array = panel["series"]
			_draw_text_shadow(plot, Vector2(50, y), "▶ " + _localize_conclusion(str(panel["label"])) + "（" + _t("x_axis_prefix") + _localize_conclusion(str(panel["x_label"])) + "）", 22, Color(0.4, 0.85, 1.0))
			y += 34.0
			for i in range(srs.size()):
				var info: Dictionary = srs[i]
				var band := Rect2(Vector2(50, y), Vector2(maxf(400.0, plot.size.x - 70.0), 112.0))
				plot.draw_rect(band, Color(0.04, 0.06, 0.12, 0.28), true)
				plot.draw_rect(band, Color("69758f"), false, 1.0)
				_draw_series_band(plot, pts, band, str(info["key"]), CURVE_COLORS[i % CURVE_COLORS.size()], str(info["label"]))
				y += 122.0
			y += 20.0
		_draw_crosshair(plot)
		return
	var points: Array = plot.get_meta("points", [])
	var series: Array = plot.get_meta("series", [])
	var x_label: String = _localize_conclusion(str(plot.get_meta("x_label", "")))
	var band_height := 112.0
	var gap := 10.0
	var rect := Rect2(Vector2(50, 16), Vector2(maxf(400.0, plot.size.x - 70.0), maxf(380.0, series.size() * (band_height + gap) + 50.0)))
	plot.draw_rect(rect, Color(0.05, 0.07, 0.14, 0.35), true)
	plot.draw_rect(rect, Color("69758f"), false, 1.5)
	if points.size() < 2:
		_draw_text_shadow(plot, Vector2(58, 46), _t("no_run_tip"), 22, Color.WHITE)
		return
	for i in range(series.size()):
		var info: Dictionary = series[i]
		var band := Rect2(rect.position + Vector2(0.0, float(i) * (band_height + gap)), Vector2(rect.size.x, band_height))
		plot.draw_rect(band, Color(0.04, 0.06, 0.12, 0.28), true)
		plot.draw_rect(band, Color("69758f"), false, 1.0)
		_draw_series_band(plot, points, band, str(info["key"]), CURVE_COLORS[i % CURVE_COLORS.size()], _localize_conclusion(str(info["label"])))
	_draw_text_shadow(plot, Vector2(rect.position.x + 8.0, rect.position.y + rect.size.y - 10.0), _t("x_axis_prefix") + x_label, 19, Color(0.9, 0.95, 1.0))
	_draw_crosshair(plot)

func _draw_crosshair(plot: Control) -> void:
	if not plot_hover or plot_bands.is_empty():
		return
	for band_info in plot_bands:
		var b: Rect2 = band_info["rect"]
		if not b.has_point(plot_mouse):
			continue
		var inner: Rect2 = band_info["inner"]
		var values: Array = band_info["values"]
		var n: int = values.size()
		if n < 2:
			return
		var range: float = plot_view_end - plot_view_start
		var frac: float = clampf((plot_mouse.x - inner.position.x) / inner.size.x, 0.0, 1.0)
		var idx: int = clampi(int(round(frac * float(n - 1))), 0, n - 1)
		var t: float = float(idx) / float(n - 1)
		var frac_i: float = plot_view_start + range * t
		var px: float = inner.position.x + inner.size.x * (frac_i - plot_view_start) / range
		var low: float = band_info["low"]
		var high: float = band_info["high"]
		var py: float = inner.position.y + inner.size.y * (1.0 - (values[idx] - low) / (high - low))
		var color: Color = band_info["color"]
		plot.draw_line(Vector2(px, inner.position.y), Vector2(px, inner.position.y + inner.size.y), Color(1.0, 1.0, 1.0, 0.35), 1.0)
		plot.draw_circle(Vector2(px, py), 5.5, Color(0.0, 0.0, 0.0, 0.85))
		plot.draw_circle(Vector2(px, py), 3.8, color.lightened(0.35))
		var text := "x=%d  y=%s" % [idx, _num_text(values[idx])]
		var box_pos := plot_mouse + Vector2(16.0, 10.0)
		if box_pos.x + 160.0 > plot.size.x:
			box_pos.x = plot_mouse.x - 176.0
		if box_pos.y + 28.0 > plot.size.y:
			box_pos.y = plot_mouse.y - 34.0
		plot.draw_rect(Rect2(box_pos, Vector2(160, 26)), Color(0.02, 0.05, 0.1, 0.92), true)
		plot.draw_rect(Rect2(box_pos, Vector2(160, 26)), Color(0.35, 0.65, 1.0, 0.8), false, 1.0)
		plot.draw_string(ThemeDB.fallback_font, box_pos + Vector2(10.0, 18.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(0.9, 1.0, 1.0))
		return

func _draw_text_shadow(plot: Control, pos: Vector2, text: String, size: int, color: Color) -> void:
	plot.draw_string(ThemeDB.fallback_font, pos + Vector2(2.0, 2.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color(0.0, 0.0, 0.0, 0.9))
	plot.draw_string(ThemeDB.fallback_font, pos, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _draw_series_band(plot: Control, points: Array, band: Rect2, key: String, color: Color, label: String) -> void:
	var values: Array[float] = []
	for point in points:
		values.append(float(point.get(key, 0.0)))
	var low: float = values.min()
	var high: float = values.max()
	if is_equal_approx(low, high):
		high = low + 1.0
	var pad_top := 30.0
	var inner := Rect2(band.position + Vector2(8.0, pad_top), Vector2(band.size.x - 16.0, band.size.y - pad_top - 6.0))
	_draw_text_shadow(plot, Vector2(band.position.x + 8.0, band.position.y + 18.0), label, 19, color)
	var stats_text := _t("stats_max_min") % [_num_text(high), _num_text(low)]
	_draw_text_shadow(plot, Vector2(band.position.x + 240.0, band.position.y + 18.0), stats_text, 18, Color(0.92, 0.96, 1.0))
	plot_bands.append({"rect": band, "inner": inner, "points": points, "key": key, "color": color, "low": low, "high": high, "values": values})
	var n: int = values.size()
	var range: float = plot_view_end - plot_view_start
	var previous := Vector2.ZERO
	for i in range(n):
		var frac: float = 0.5
		if n > 1:
			frac = plot_view_start + range * float(i) / float(n - 1)
		var px: float = inner.position.x + inner.size.x * (frac - plot_view_start) / range
		var py: float = inner.position.y + inner.size.y * (1.0 - (values[i] - low) / (high - low))
		var current := Vector2(px, py)
		if i > 0:
			plot.draw_line(previous, current, Color(0.0, 0.0, 0.0, 0.8), 5.5, true)
			plot.draw_line(previous, current, color, 3.2, true)
		else:
			plot.draw_circle(current, 4.0, color)
		previous = current

func _num_text(value: float) -> String:
	var a: float = absf(value)
	if a != 0.0 and (a >= 1000.0 or a < 0.001):
		var exp: int = int(floor(log(a) / log(10.0)))
		var mantissa: float = value / pow(10.0, exp)
		return "%.2fe%d" % [mantissa, exp]
	return "%.2f" % value

# ============ 服务元数据 ============
func _fetch_metadata() -> void:
	var req := HTTPRequest.new()
	add_child(req)
	req.request_completed.connect(func(_result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
		if code == 200:
			var parsed = JSON.parse_string(body.get_string_from_utf8())
			if parsed is Dictionary:
				for model in parsed.get("models", []):
					metadata[model["model_id"]] = model
				if not work_root.visible:
					pass
		req.queue_free()
	)
	req.request(SERVICE_URL + "/models")

# ============ 行星装饰 ============
func _update_planet_material() -> void:
	pass
