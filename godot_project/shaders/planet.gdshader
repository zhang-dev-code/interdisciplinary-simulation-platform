shader_type spatial;
render_mode cull_back;

uniform float world_seed = 1.0;
uniform float temperature : hint_range(0.0, 1.0) = 0.5;
uniform float moisture : hint_range(0.0, 1.0) = 0.5;

varying vec3 local_pos;

float hash31(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.yzx + 33.33);
	return fract((p.x + p.y) * p.z);
}

float noise3(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(hash31(i), hash31(i + vec3(1,0,0)), f.x), mix(hash31(i + vec3(0,1,0)), hash31(i + vec3(1,1,0)), f.x), f.y), mix(mix(hash31(i + vec3(0,0,1)), hash31(i + vec3(1,0,1)), f.x), mix(hash31(i + vec3(0,1,1)), hash31(i + vec3(1,1,1)), f.x), f.y), f.z);
}

void vertex() {
	vec3 direction = normalize(VERTEX);
	float n = noise3(direction * 5.0 + vec3(world_seed * 0.013));
	n += 0.45 * noise3(direction * 11.0 + vec3(world_seed * 0.031));
	float displacement = (n - 0.68) * 0.32;
	VERTEX += direction * displacement;
	local_pos = direction;
}

void fragment() {
	vec3 p = normalize(local_pos);
	float terrain = noise3(p * 5.0 + vec3(world_seed * 0.013));
	terrain += 0.45 * noise3(p * 11.0 + vec3(world_seed * 0.031));
	float polar = abs(p.y);
	float sea = 0.52 - moisture * 0.10;
	vec3 ocean = mix(vec3(0.025, 0.13, 0.34), vec3(0.04, 0.42, 0.58), moisture);
	vec3 dry_land = mix(vec3(0.68, 0.43, 0.20), vec3(0.55, 0.30, 0.14), temperature);
	vec3 lush_land = mix(vec3(0.38, 0.48, 0.22), vec3(0.16, 0.38, 0.19), moisture);
	vec3 land = mix(dry_land, lush_land, smoothstep(0.15, 0.8, moisture));
	vec3 color = mix(ocean, land, smoothstep(sea - 0.025, sea + 0.025, terrain));
	float snow = smoothstep(0.68 - temperature * 0.22, 0.88 - temperature * 0.18, polar + terrain * 0.18);
	color = mix(color, vec3(0.88, 0.93, 1.0), snow);
	ALBEDO = color;
	ROUGHNESS = 0.88;
}
