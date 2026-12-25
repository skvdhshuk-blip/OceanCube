#ifndef SURFACE_DETAIL_INCLUDED
#define SURFACE_DETAIL_INCLUDED

// Small-scale surface noise for ripple normals and foam break-up. No uniforms, no built-ins.
// The lattice repeats every 256 cells, so a scroll of N * 0.256 cells per second is seamless
// when the simulation clock wraps at 1000 s.

float detail_hash(vec2 cell) {
	uvec2 q = uvec2(ivec2(mod(cell, 256.0)));
	uint n = q.x * 1597334677u ^ q.y * 3812015801u;
	n = (n ^ (n >> 16u)) * 2654435769u;
	return float(n >> 8u) / 16777215.0;
}

// x = value in 0..1, yz = its gradient per cell.
vec3 detail_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 f = p - cell;
	vec2 u = f * f * (3.0 - 2.0 * f);
	vec2 du = 6.0 * f * (1.0 - f);
	float a = detail_hash(cell);
	float b = detail_hash(cell + vec2(1.0, 0.0));
	float c = detail_hash(cell + vec2(0.0, 1.0));
	float d = detail_hash(cell + vec2(1.0, 1.0));
	float k = a - b - c + d;
	return vec3(
		a + (b - a) * u.x + (c - a) * u.y + k * u.x * u.y,
		du * vec2(b - a + k * u.y, c - a + k * u.x));
}

#endif
