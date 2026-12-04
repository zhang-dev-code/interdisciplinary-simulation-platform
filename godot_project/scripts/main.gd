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
var param_box: VBoxContainer
var splash: Control
var splash_atom: Control
var splash_tex: TextureRect
var splash_time := 0.0
var splash_done := false
var splash_fade_start := -1.0
var title_fix_frames := 0
var title_done := false

func _process(delta: float) -> void:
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
		get_window().title = "跨学科仿真协同平台 (ISCP)"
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
	layer.add_child(home_root)
	_build_home()
	catalog_root = Control.new()
	catalog_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	catalog_root.visible = false
	layer.add_child(catalog_root)
	_build_catalog()
	work_root = Control.new()
	work_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	work_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	work_root.visible = false
	layer.add_child(work_root)
	_build_workbench()
	_build_splash(layer)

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

func _label(parent: Control, text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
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
	var title := _label(v, "跨学科仿真协同平台", 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var subtitle := _label(v, "第 1 步：选择要模拟的学科（可多选），下一步进入模型目录。", 26)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
	home_status = _label(v, "已选择：航天", 26)
	home_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var enter := Button.new()
	enter.text = "下一步：模型目录  →"
	enter.custom_minimum_size.y = 88
	enter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enter.add_theme_font_size_override("font_size", 34)
	enter.pressed.connect(_enter_catalog)
	v.add_child(enter)
	_refresh_discipline_buttons()

func _refresh_discipline_buttons() -> void:
	for d in DISCIPLINES:
		var disc_id: String = str(d["id"])
		var btn: Button = discipline_buttons.get(disc_id)
		if btn == null:
			continue
		var on := disc_id in selected_disciplines
		btn.button_pressed = on
		btn.text = ("✓ " if on else "○ ") + str(d["label"])
		btn.modulate = Color(0.55, 1.0, 1.0) if on else Color(1.0, 1.0, 1.0)
	var names: Array[String] = []
	for d in DISCIPLINES:
		if str(d["id"]) in selected_disciplines:
			names.append(str(d["label"]))
	home_status.text = "已选择：" + ("、".join(names) if names.size() > 0 else "（未选择）")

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

func _load_selection() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SAVE_PATH) == OK:
		var saved: Array = cfg.get_value("disciplines", "selected", [])
		if saved.size() > 0:
			selected_disciplines.clear()
			for item in saved:
				selected_disciplines.append(str(item))
		project_dir = str(cfg.get_value("settings", "project_dir", DEFAULT_PROJECT_DIR))
	_refresh_discipline_buttons()

func _enter_catalog() -> void:
	if selected_disciplines.is_empty():
		home_status.text = "请至少选择一个学科再进入。"
		return
	home_root.visible = false
	work_root.visible = false
	catalog_root.visible = true
	_apply_background(selected_disciplines[0] if selected_disciplines.size() > 0 else "")
	_refresh_catalog()

func _enter_workbench() -> void:
	if active_models.is_empty():
		catalog_status.text = "请至少勾选一个模型再进入。"
		return
	catalog_root.visible = false
	work_root.visible = true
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
	var title := _label(v, "模型目录", 52)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var subtitle := _label(v, "第 2 步：勾选要加入仿真的模型（按学科分组），然后进入工作台。", 26)
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var search_row := HBoxContainer.new()
	search_row.add_theme_constant_override("separation", 8)
	v.add_child(search_row)
	search_edit = LineEdit.new()
	search_edit.placeholder_text = "🔍 输入关键词（如：温度 / 博弈 / 迁移）"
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
	var search_btn := Button.new()
	search_btn.text = "🔍 搜索"
	search_btn.custom_minimum_size.y = 60
	search_btn.add_theme_font_size_override("font_size", 24)
	search_btn.pressed.connect(_refresh_catalog)
	search_row.add_child(search_btn)
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(scroll)
	catalog_list = VBoxContainer.new()
	catalog_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	catalog_list.add_theme_constant_override("separation", 16)
	scroll.add_child(catalog_list)
	catalog_status = _label(v, "已选模型：0 个", 26)
	catalog_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	var back := Button.new()
	back.text = "← 返回首页"
	back.custom_minimum_size.y = 76
	back.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	back.add_theme_font_size_override("font_size", 30)
	back.pressed.connect(_goto_home)
	row.add_child(back)
	var enter := Button.new()
	enter.text = "进入工作台  →"
	enter.custom_minimum_size.y = 76
	enter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	enter.add_theme_font_size_override("font_size", 30)
	enter.pressed.connect(_enter_workbench)
	row.add_child(enter)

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
				var hay: String = (str(MODEL_LABELS.get(mid, mid)) + " " + str(MODEL_DESCS.get(mid, "")) + " " + mid + " " + str(d["label"])).to_lower()
				if query in hay:
					matched.append({"disc": str(d["label"]), "disc_id": str(d["id"]), "model": mid})
		var info := Label.new()
		info.text = ("搜索“%s”：找到 %d 个相关模型（点击即可勾选，未选学科会自动加入）" % [search_edit.text, matched.size()]) if matched.size() > 0 else ("未找到与“%s”相关的模型，试试其他关键词" % search_edit.text)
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
		head.text = "—— " + str(d["label"]) + " ——"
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
		btn.text = ("✓ " if on else "○ ") + str(MODEL_LABELS.get(model_id, model_id)) + "  ——  " + str(MODEL_DESCS.get(model_id, ""))
		btn.modulate = Color(0.55, 1.0, 1.0) if on else Color(1.0, 1.0, 1.0)

func _update_catalog_status() -> void:
	catalog_status.text = "已选模型：%d 个" % active_models.size()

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
	_label(toolbox_box, "已选模型", 34)
	var back := Button.new()
	back.text = "← 返回目录"
	back.add_theme_font_size_override("font_size", 25)
	back.pressed.connect(_enter_catalog)
	toolbox_box.add_child(back)
	var home_btn := Button.new()
	home_btn.text = "← 返回首页"
	home_btn.add_theme_font_size_override("font_size", 25)
	home_btn.pressed.connect(_goto_home)
	toolbox_box.add_child(home_btn)
	# ---- 项目管理 ----
	var proj_sec := VBoxContainer.new()
	proj_sec.name = "ProjectSection"
	proj_sec.add_theme_constant_override("separation", 8)
	toolbox_box.add_child(proj_sec)
	var proj_head := Label.new()
	proj_head.text = "—— 项目管理 ——"
	proj_head.add_theme_color_override("font_color", Color(0.95, 0.85, 0.4))
	proj_head.add_theme_font_size_override("font_size", 22)
	proj_sec.add_child(proj_head)
	folder_label = Label.new()
	folder_label.add_theme_font_size_override("font_size", 17)
	folder_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	proj_sec.add_child(folder_label)
	var folder_row := HBoxContainer.new()
	folder_row.add_theme_constant_override("separation", 4)
	proj_sec.add_child(folder_row)
	folder_name_edit = LineEdit.new()
	folder_name_edit.placeholder_text = "桌面新建文件夹名"
	folder_name_edit.add_theme_font_size_override("font_size", 19)
	folder_name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	folder_row.add_child(folder_name_edit)
	var new_folder_btn := Button.new()
	new_folder_btn.text = "📁 新建"
	new_folder_btn.add_theme_font_size_override("font_size", 19)
	new_folder_btn.pressed.connect(_new_project_folder)
	folder_row.add_child(new_folder_btn)
	var pick_btn := Button.new()
	pick_btn.text = "选择文件夹…"
	pick_btn.add_theme_font_size_override("font_size", 19)
	pick_btn.pressed.connect(_open_folder_dialog)
	proj_sec.add_child(pick_btn)
	project_name_edit = LineEdit.new()
	project_name_edit.placeholder_text = "项目名称"
	project_name_edit.text = "新项目"
	project_name_edit.add_theme_font_size_override("font_size", 21)
	proj_sec.add_child(project_name_edit)
	var save_btn := Button.new()
	save_btn.text = "💾 保存项目"
	save_btn.add_theme_font_size_override("font_size", 23)
	save_btn.pressed.connect(_save_project)
	proj_sec.add_child(save_btn)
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
	folder_dialog.title = "选择项目文件夹"
	folder_dialog.dir_selected.connect(_on_folder_selected)
	add_child(folder_dialog)
	_update_folder_label()
	_refresh_project_list()
	var workspace := VBoxContainer.new()
	workspace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	workspace.add_theme_constant_override("separation", 12)
	root.add_child(workspace)
	var title_label := _label(workspace, "仿真工作区", 40)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var run_row := HBoxContainer.new()
	workspace.add_child(run_row)
	var run := Button.new()
	run.text = "▶ 运行仿真"
	run.custom_minimum_size.y = 68
	run.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	run.add_theme_font_size_override("font_size", 30)
	run.pressed.connect(_run_simulation)
	run_row.add_child(run)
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
	_label(rv, "参数设置", 34)
	seed_label = Label.new()
	seed_label.add_theme_font_size_override("font_size", 25)
	rv.add_child(seed_label)
	param_box = VBoxContainer.new()
	param_box.name = "ParamBox"
	param_box.add_theme_constant_override("separation", 10)
	rv.add_child(param_box)

func _goto_home() -> void:
	work_root.visible = false
	catalog_root.visible = false
	home_root.visible = true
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
	head.text = "—— 已选模型 (%d 个) ——" % active_models.size()
	head.add_theme_color_override("font_color", Color(0.4, 0.85, 1.0))
	head.add_theme_font_size_override("font_size", 26)
	section.add_child(head)
	if active_models.is_empty():
		var tip := Label.new()
		tip.text = "返回目录勾选模型"
		tip.add_theme_font_size_override("font_size", 22)
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		section.add_child(tip)
	for model_id in active_models:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 4)
		section.add_child(row)
		var name_label := Label.new()
		name_label.text = "● " + str(MODEL_LABELS.get(model_id, model_id))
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
	folder_label.text = "项目文件夹：\n" + project_dir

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
	project_status.text = "已使用文件夹：" + name

func _open_folder_dialog() -> void:
	if folder_dialog != null:
		folder_dialog.popup_centered_ratio(0.7)

func _on_folder_selected(path: String) -> void:
	project_dir = path
	_save_selection()
	_update_folder_label()
	_refresh_project_list()
	project_status.text = "已切换文件夹"

func _save_project() -> void:
	var name := project_name_edit.text.strip_edges()
	if name == "":
		name = "新项目"
	DirAccess.make_dir_recursive_absolute(project_dir)
	var data := {
		"disciplines": selected_disciplines,
		"models": active_models,
		"parameters": model_parameters,
		"saved_at": Time.get_datetime_string_from_system(),
	}
	var f := FileAccess.open(project_dir + "/" + name + ".json", FileAccess.WRITE)
	if f == null:
		project_status.text = "保存失败：" + str(FileAccess.get_open_error())
		return
	f.store_string(JSON.stringify(data))
	f.close()
	project_status.text = "已保存：" + name
	_refresh_project_list()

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
		project_status.text = "读取失败"
		return
	var parsed = JSON.parse_string(f.get_as_text())
	f.close()
	if not parsed is Dictionary:
		project_status.text = "项目文件损坏"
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
	project_status.text = "已加载：" + base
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
	project_status.text = "已删除：" + base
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
	_label(v, "模型流程与仿真结果", 34)
	var row := HFlowContainer.new()
	row.alignment = FlowContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("h_separation", 12)
	row.add_theme_constant_override("v_separation", 10)
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(row)
	if active_models.is_empty():
		_label(row, "从左侧工具栏添加模型", 20)
	else:
		for i in range(active_models.size()):
			var model_id: String = active_models[i]
			var card := Button.new()
			card.custom_minimum_size = Vector2(240, 140)
			card.add_theme_font_size_override("font_size", 26)
			card.text = "● " + str(MODEL_LABELS.get(model_id, model_id)) + "\n\n点击编辑参数"
			card.pressed.connect(_select_model.bind(model_id))
			row.add_child(card)
			if i < active_models.size() - 1:
				_label(row, "→", 28)
	result_label = _label(v, "", 22)
	_label(v, "结果曲线", 28)
	var inner := VBoxContainer.new()
	inner.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inner.add_theme_constant_override("separation", 12)
	v.add_child(inner)
	result_plot = Control.new()
	result_plot.custom_minimum_size = Vector2(650, 440)
	result_plot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	result_plot.draw.connect(_draw_curves.bind(result_plot))
	inner.add_child(result_plot)
	_label(inner, "智能总结", 28)
	concl_explain = _label(inner, "", 22)
	concl_use = _label(inner, "", 22)

# ============ 参数面板 ============
func _show_parameters() -> void:
	if param_box == null:
		return
	for child in param_box.get_children().duplicate():
		child.free()
	if selected_model == "":
		seed_label.text = "当前模型：未选择"
		return
	seed_label.text = "当前模型：" + str(MODEL_LABELS.get(selected_model, selected_model))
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
		_label(box, str(_parameter_label(key)) + "  (" + str(spec.get("unit", "")) + ")", 24)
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
		d.text = "结果单位：位置 m、速度 m/s、密度 kg/m³"
		d.add_theme_font_size_override("font_size", 22)
		param_box.add_child(d)

func _parameter_label(key: String) -> String:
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
	return names.get(key, key)

func _set_parameter(value: float, model_id: String, key: String) -> void:
	model_parameters[model_id][key] = value

# ============ 运行仿真 ============
func _run_simulation() -> void:
	if active_models.is_empty():
		_show_service_error("请先在左侧工具栏添加模型。")
		return
	var payload_workflow: Array = active_models.duplicate()
	var chain_members: Array[String] = []
	for m in payload_workflow:
		if m == "gmat_orbit" or m == "nrlmsis" or m == "drag":
			chain_members.append(str(m))
	var chain_ok := chain_members.size() == 3
	var standalone_ok: bool = chain_members.size() == 0 and payload_workflow.size() >= 1
	if not chain_ok and not standalone_ok:
		result_label.text = "模型组合不支持：航天链路需三件齐全（碎片轨道 + 大气密度 + 大气阻力）；其他模型可单独或任意多个联合（多个时自动进行学科交叉耦合仿真）。"
		return
	if chain_ok:
		payload_workflow = ["gmat_orbit", "nrlmsis", "drag"]
	var payload := {"workflow": payload_workflow, "parameters": model_parameters}
	if not await _ensure_service():
		_show_service_error("仿真服务未启动，自动拉起失败。请手动运行 start_service.bat。")
		return
	result_label.text = "正在运行仿真适配器…"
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
		result_label.text = "运行失败：" + (str(data.get("error", "未知错误")) if data is Dictionary else "服务返回无效数据")
		return
	_apply_result(data)

func _show_service_error(message: String) -> void:
	result_label.text = "服务不可用：" + message

func _apply_result(data: Dictionary) -> void:
	var points: Array = data.get("points", [])
	var series: Array = data.get("series", [])
	var x_label: String = str(data.get("x_label", "横轴"))
	var mode := "模拟数据" if data.get("mock", false) else "求解器结果"
	var lines: Array[String] = []
	lines.append("%s | %d 个采样点 | 横轴：%s" % [mode, points.size(), x_label])
	for s in series:
		var info: Dictionary = s
		var key: String = str(info["key"])
		var label: String = str(info["label"])
		var vals: Array[float] = []
		for p in points:
			vals.append(float(p.get(key, 0.0)))
		if vals.size() > 0:
			lines.append("%s：最大 %s，最小 %s" % [label, _num_text(vals.max()), _num_text(vals.min())])
	result_label.text = "\n".join(lines)
	result_plot.set_meta("points", points)
	result_plot.set_meta("series", series)
	result_plot.set_meta("x_label", x_label)
	result_plot.set_meta("panels", data.get("panels", []))
	if data.has("panels") and (data["panels"] as Array).size() > 0:
		var total := 0.0
		for panel in data["panels"]:
			total += 40.0 + float((panel["series"] as Array).size()) * 122.0 + 20.0
		result_plot.custom_minimum_size.y = total + 20.0
	else:
		result_plot.custom_minimum_size.y = 60.0 + float(series.size()) * 122.0
	result_plot.queue_redraw()
	if concl_explain != null and data.has("conclusion"):
		var concl: Dictionary = data["conclusion"]
		var extra_text := ""
		if data.has("couplings") and (data["couplings"] as Array).size() > 0:
			extra_text = "\n🔗 耦合报告："
			for c in data["couplings"]:
				extra_text += "\n  · " + str(c.get("name", "")) + "：" + str(c.get("desc", "")) + "（参数调整 " + str(c.get("final_delta", 0.0)) + "）"
		concl_explain.text = str(concl.get("explanation", "")) + extra_text
		var uses: Array = concl.get("uses", [])
		if uses.size() > 0:
			concl_use.text = "本模型可用于" + "、".join(uses)
		else:
			concl_use.text = ""

# ============ 曲线绘制 ============
func _draw_curves(plot: Control) -> void:
	var panels: Array = plot.get_meta("panels", [])
	if panels.size() > 0:
		var y := 16.0
		for panel in panels:
			var pts: Array = panel["points"]
			var srs: Array = panel["series"]
			_draw_text_shadow(plot, Vector2(50, y), "▶ " + str(panel["label"]) + "（横轴：" + str(panel["x_label"]) + "）", 22, Color(0.4, 0.85, 1.0))
			y += 34.0
			for i in range(srs.size()):
				var info: Dictionary = srs[i]
				var band := Rect2(Vector2(50, y), Vector2(maxf(400.0, plot.size.x - 70.0), 112.0))
				plot.draw_rect(band, Color(0.04, 0.06, 0.12, 0.28), true)
				plot.draw_rect(band, Color("69758f"), false, 1.0)
				_draw_series_band(plot, pts, band, str(info["key"]), CURVE_COLORS[i % CURVE_COLORS.size()], str(info["label"]))
				y += 122.0
			y += 20.0
		return
	var points: Array = plot.get_meta("points", [])
	var series: Array = plot.get_meta("series", [])
	var x_label: String = str(plot.get_meta("x_label", ""))
	var band_height := 112.0
	var gap := 10.0
	var rect := Rect2(Vector2(50, 16), Vector2(maxf(400.0, plot.size.x - 70.0), maxf(380.0, series.size() * (band_height + gap) + 50.0)))
	plot.draw_rect(rect, Color(0.05, 0.07, 0.14, 0.35), true)
	plot.draw_rect(rect, Color("69758f"), false, 1.5)
	if points.size() < 2:
		_draw_text_shadow(plot, Vector2(58, 46), "运行后在此显示结果曲线", 22, Color.WHITE)
		return
	for i in range(series.size()):
		var info: Dictionary = series[i]
		var band := Rect2(rect.position + Vector2(0.0, float(i) * (band_height + gap)), Vector2(rect.size.x, band_height))
		plot.draw_rect(band, Color(0.04, 0.06, 0.12, 0.28), true)
		plot.draw_rect(band, Color("69758f"), false, 1.0)
		_draw_series_band(plot, points, band, str(info["key"]), CURVE_COLORS[i % CURVE_COLORS.size()], str(info["label"]))
	_draw_text_shadow(plot, Vector2(rect.position.x + 8.0, rect.position.y + rect.size.y - 10.0), "横轴：" + x_label, 19, Color(0.9, 0.95, 1.0))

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
	var stats_text := "最大 %s    最小 %s" % [_num_text(high), _num_text(low)]
	_draw_text_shadow(plot, Vector2(band.position.x + 240.0, band.position.y + 18.0), stats_text, 18, Color(0.92, 0.96, 1.0))
	var previous := Vector2.ZERO
	for i in range(values.size()):
		var px: float = inner.position.x + inner.size.x * float(i) / float(values.size() - 1)
		var py: float = inner.position.y + inner.size.y * (1.0 - (values[i] - low) / (high - low))
		var current := Vector2(px, py)
		if i > 0:
			plot.draw_line(previous, current, Color(0.0, 0.0, 0.0, 0.8), 5.5, true)
			plot.draw_line(previous, current, color, 3.2, true)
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
