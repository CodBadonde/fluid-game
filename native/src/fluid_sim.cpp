#include "fluid_sim.h"

#include <godot_cpp/classes/engine.hpp>
#include <godot_cpp/classes/image.hpp>
#include <godot_cpp/classes/rendering_server.hpp>
#include <godot_cpp/classes/time.hpp>
#include <godot_cpp/core/class_db.hpp>

#include <algorithm>
#include <cmath>
#include <cstdint>

using namespace godot;

namespace {
constexpr int MAX_NEIGHBOURS = 96;

inline int clampi(int v, int lo, int hi) {
	return v < lo ? lo : (v > hi ? hi : v);
}

// Small deterministic PRNG so resets look the same every time.
struct Rng {
	uint32_t s = 0x9E3779B9u;
	float next() {
		s ^= s << 13;
		s ^= s >> 17;
		s ^= s << 5;
		return (s & 0xFFFFFF) / float(0x1000000);
	}
};
} // namespace

FluidSim::FluidSim() {
	_rebuild_grid_dims();
	_rebuild_segment_grid();
}

FluidSim::~FluidSim() {
	if (multimesh.is_valid()) {
		RenderingServer::get_singleton()->free_rid(multimesh);
	}
}

void FluidSim::_bind_methods() {
	ClassDB::bind_method(D_METHOD("reset", "count", "spawn_rect"), &FluidSim::reset);
	ClassDB::bind_method(D_METHOD("set_positions", "points"), &FluidSim::set_positions);
	ClassDB::bind_method(D_METHOD("set_segments", "points", "radii"), &FluidSim::set_segments);
	ClassDB::bind_method(D_METHOD("count_in_rect", "rect"), &FluidSim::count_in_rect);
	ClassDB::bind_method(D_METHOD("get_average_speed"), &FluidSim::get_average_speed);
	ClassDB::bind_method(D_METHOD("get_positions"), &FluidSim::get_positions);
	ClassDB::bind_method(D_METHOD("get_particle_count"), &FluidSim::get_particle_count);
	ClassDB::bind_method(D_METHOD("get_last_step_ms"), &FluidSim::get_last_step_ms);
	ClassDB::bind_method(D_METHOD("get_last_substeps"), &FluidSim::get_last_substeps);
	ClassDB::bind_method(D_METHOD("step_once"), &FluidSim::step_once);
	ClassDB::bind_method(D_METHOD("set_markers", "centers", "radii"), &FluidSim::set_markers);
	ClassDB::bind_method(D_METHOD("get_marker_counts"), &FluidSim::get_marker_counts);

#define FS_PROP(type, name, setter, getter)                                       \
	ClassDB::bind_method(D_METHOD(#setter, "value"), &FluidSim::setter);          \
	ClassDB::bind_method(D_METHOD(#getter), &FluidSim::getter);                   \
	ADD_PROPERTY(PropertyInfo(Variant::type, #name), #setter, #getter);

	FS_PROP(VECTOR2, world_size, set_world_size, get_world_size)
	FS_PROP(FLOAT, radius, set_radius, get_radius)
	FS_PROP(FLOAT, rest_density, set_rest_density, get_rest_density)
	FS_PROP(FLOAT, stiffness, set_stiffness, get_stiffness)
	FS_PROP(FLOAT, near_stiffness, set_near_stiffness, get_near_stiffness)
	FS_PROP(VECTOR2, gravity_px, set_gravity_px, get_gravity_px)
	FS_PROP(FLOAT, viscosity, set_viscosity, get_viscosity)
	FS_PROP(FLOAT, rest_damping, set_rest_damping, get_rest_damping)
	FS_PROP(FLOAT, wall_friction, set_wall_friction, get_wall_friction)
	FS_PROP(FLOAT, particle_draw_radius, set_particle_draw_radius, get_particle_draw_radius)
	FS_PROP(BOOL, paused, set_paused, is_paused)
	FS_PROP(FLOAT, steps_per_second, set_steps_per_second, get_steps_per_second)
	FS_PROP(INT, max_substeps, set_max_substeps, get_max_substeps)
#undef FS_PROP
}

// ---------------------------------------------------------------- setup

void FluidSim::set_world_size(const Vector2 &p_size) {
	world_size = p_size;
	_rebuild_grid_dims();
	_rebuild_segment_grid();
}

void FluidSim::set_radius(float p_h) {
	h = std::max(2.0f, p_h);
	max_speed = 0.45f * h;
	particle_radius = 0.25f * h;
	_rebuild_grid_dims();
}

void FluidSim::set_particle_draw_radius(float v) {
	draw_radius = v;
	if (quad.is_valid()) {
		quad->set_size(Vector2(2 * draw_radius, 2 * draw_radius));
	}
}

void FluidSim::_rebuild_grid_dims() {
	gw = std::max(1, int(std::ceil(world_size.x / h)));
	gh = std::max(1, int(std::ceil(world_size.y / h)));
	cell_start.assign(gw * gh + 1, 0);
	cell_count.assign(gw * gh, 0);
}

void FluidSim::reset(int p_count, const Rect2 &p_spawn) {
	count = std::max(0, p_count);
	x.resize(count);
	y.resize(count);
	px.resize(count);
	py.resize(count);
	vx.assign(count, 0.0f);
	vy.assign(count, 0.0f);
	tx.resize(count);
	ty.resize(count);
	tpx.resize(count);
	tpy.resize(count);
	cell_of.resize(count);
	order.resize(count);
	flags.assign(count, 0);
	tflags.resize(count);
	for (int &m : mk_count) {
		m = 0;
	}

	// Fill the spawn rect from the bottom up on a hex lattice.
	float s = 0.42f * h; // roughly the spacing water settles at
	const float w = p_spawn.size.x;
	int per_row = std::max(1, int(w / s));
	int rows = (count + per_row - 1) / per_row;
	// If it would overflow the rect, pack tighter (it will settle).
	if (rows * s * 0.866f > p_spawn.size.y && rows > 0) {
		float scale = std::sqrt((p_spawn.size.y) / (rows * s * 0.866f));
		s *= std::max(0.6f, scale);
		per_row = std::max(1, int(w / s));
	}
	Rng rng;
	for (int i = 0; i < count; i++) {
		int row = i / per_row;
		int col = i % per_row;
		float fx = p_spawn.position.x + s * 0.5f + col * s + ((row & 1) ? s * 0.5f : 0.0f);
		float fy = p_spawn.position.y + p_spawn.size.y - s * 0.5f - row * s * 0.866f;
		fx += (rng.next() - 0.5f) * 0.1f * s;
		x[i] = px[i] = fx;
		y[i] = py[i] = fy;
	}
	accumulator = 0.0;
	if (render_ready) {
		RenderingServer::get_singleton()->multimesh_allocate_data(multimesh, count, RenderingServer::MULTIMESH_TRANSFORM_2D, true, false);
		render_buf.resize(count * 12);
		_upload_render();
	}
}

// Starts the water from exact positions (at rest), e.g. water shaped like letters.
void FluidSim::set_positions(const PackedVector2Array &p_points) {
	reset(p_points.size(), Rect2(0, 0, 1, 1));
	for (int i = 0; i < count; i++) {
		Vector2 p = p_points[i];
		x[i] = px[i] = p.x;
		y[i] = py[i] = p.y;
	}
	if (render_ready) {
		_upload_render();
	}
}

void FluidSim::set_segments(const PackedVector2Array &p_points, const PackedFloat32Array &p_radii) {
	segs.clear();
	const int n = p_points.size() / 2;
	segs.reserve(n);
	for (int i = 0; i < n; i++) {
		Vector2 a = p_points[i * 2];
		Vector2 b = p_points[i * 2 + 1];
		Seg s;
		s.ax = a.x;
		s.ay = a.y;
		s.bx = b.x;
		s.by = b.y;
		float dx = b.x - a.x, dy = b.y - a.y;
		s.len = std::sqrt(dx * dx + dy * dy);
		if (s.len > 1e-4f) {
			s.nx = -dy / s.len;
			s.ny = dx / s.len;
		} else {
			s.nx = 0;
			s.ny = -1;
		}
		s.r = i < p_radii.size() ? p_radii[i] : 4.0f;
		segs.push_back(s);
	}
	_rebuild_segment_grid();
}

void FluidSim::_rebuild_segment_grid() {
	seg_gw = std::max(1, int(std::ceil(world_size.x / seg_cell)));
	seg_gh = std::max(1, int(std::ceil(world_size.y / seg_cell)));
	const int ncell = seg_gw * seg_gh;
	std::vector<int> counts(ncell, 0);
	auto for_cells = [&](const Seg &s, auto &&fn) {
		float pad = s.r + particle_radius + max_speed;
		int x0 = clampi(int((std::min(s.ax, s.bx) - pad) / seg_cell), 0, seg_gw - 1);
		int x1 = clampi(int((std::max(s.ax, s.bx) + pad) / seg_cell), 0, seg_gw - 1);
		int y0 = clampi(int((std::min(s.ay, s.by) - pad) / seg_cell), 0, seg_gh - 1);
		int y1 = clampi(int((std::max(s.ay, s.by) + pad) / seg_cell), 0, seg_gh - 1);
		for (int cy = y0; cy <= y1; cy++) {
			for (int cx = x0; cx <= x1; cx++) {
				// Skip cells the (padded) segment doesn't come near.
				float ccx = (cx + 0.5f) * seg_cell, ccy = (cy + 0.5f) * seg_cell;
				float dx = s.bx - s.ax, dy = s.by - s.ay;
				float t = s.len > 1e-4f ? ((ccx - s.ax) * dx + (ccy - s.ay) * dy) / (s.len * s.len) : 0.0f;
				t = std::clamp(t, 0.0f, 1.0f);
				float qx = s.ax + dx * t - ccx, qy = s.ay + dy * t - ccy;
				float lim = pad + seg_cell * 0.7072f;
				if (qx * qx + qy * qy > lim * lim) {
					continue;
				}
				fn(cy * seg_gw + cx);
			}
		}
	};
	for (const Seg &s : segs) {
		for_cells(s, [&](int c) { counts[c]++; });
	}
	seg_cell_start.assign(ncell + 1, 0);
	for (int c = 0; c < ncell; c++) {
		seg_cell_start[c + 1] = seg_cell_start[c] + counts[c];
	}
	seg_cell_items.assign(seg_cell_start[ncell], 0);
	std::vector<int> fill(seg_cell_start.begin(), seg_cell_start.end() - 1);
	for (int i = 0; i < (int)segs.size(); i++) {
		for_cells(segs[i], [&](int c) { seg_cell_items[fill[c]++] = i; });
	}
}

// ---------------------------------------------------------------- simulation

void FluidSim::step_once() {
	const float gx = gravity.x, gy = gravity.y;
	const float ms2 = max_speed * max_speed;
	for (int i = 0; i < count; i++) {
		float vxi = vx[i] + gx, vyi = vy[i] + gy;
		float s2 = vxi * vxi + vyi * vyi;
		if (s2 > ms2) {
			float k = max_speed / std::sqrt(s2);
			vxi *= k;
			vyi *= k;
		}
		px[i] = x[i];
		py[i] = y[i];
		x[i] += vxi;
		y[i] += vyi;
	}
	_build_grid();
	_relax();
	_collide();
	for (int i = 0; i < count; i++) {
		vx[i] = x[i] - px[i];
		vy[i] = y[i] - py[i];
	}
	if (!mk_x.empty()) {
		_update_markers();
	}
	if (viscosity > 0.0f) {
		_smooth_velocities();
	}
	if (rest_damping > 0.0f) {
		// Water that is barely moving settles instead of buzzing. Fades out
		// smoothly above ~0.5 px/step so flowing water is unaffected.
		const float lim = 0.5f;
		for (int i = 0; i < count; i++) {
			float s2 = vx[i] * vx[i] + vy[i] * vy[i];
			if (s2 < lim * lim) {
				float k = 1.0f - rest_damping * (1.0f - std::sqrt(s2) / lim);
				vx[i] *= k;
				vy[i] *= k;
			}
		}
	}
}

// XSPH-style viscosity: nudge each pair of neighbours toward their shared
// velocity. Pairwise and symmetric, so the water's overall momentum is kept
// (it still flows and splashes) but the particle-vs-particle buzzing that
// makes resting water look "alive" is damped out.
void FluidSim::_smooth_velocities() {
	const float h2 = h * h;
	const float inv_h = 1.0f / h;
	const float c = viscosity * 0.5f;
	const float *X = x.data();
	const float *Y = y.data();
	float *VX = vx.data();
	float *VY = vy.data();
	const int *CS = cell_start.data();
	for (int i = 0; i < count; i++) {
		const int cell = cell_of[i];
		const int cx = cell % gw, cy = cell / gw;
		const int xa = cx > 0 ? cx - 1 : 0;
		const int xb = cx < gw - 1 ? cx + 1 : gw - 1;
		const int yb = cy < gh - 1 ? cy + 1 : gh - 1;
		const float xi = X[i], yi = Y[i];
		// Visit each pair once: j > i, rows cy..cy+1 (sorted order makes
		// every earlier row's pairs already done).
		for (int ry = cy; ry <= yb; ry++) {
			int start = CS[ry * gw + xa];
			const int end = CS[ry * gw + xb + 1];
			if (start <= i) {
				start = i + 1;
			}
			for (int j = start; j < end; j++) {
				float dx = X[j] - xi, dy = Y[j] - yi;
				float r2 = dx * dx + dy * dy;
				if (r2 >= h2) {
					continue;
				}
				float q = 1.0f - std::sqrt(r2) * inv_h;
				float w = c * q * q;
				float dvx = (VX[j] - VX[i]) * w, dvy = (VY[j] - VY[i]) * w;
				VX[i] += dvx;
				VY[i] += dvy;
				VX[j] -= dvx;
				VY[j] -= dvy;
			}
		}
	}
}

void FluidSim::set_markers(const PackedVector2Array &p_centers, const PackedFloat32Array &p_radii) {
	const int n = std::min<int>(8, p_centers.size());
	mk_x.resize(n);
	mk_y.resize(n);
	mk_r2.resize(n);
	for (int m = 0; m < n; m++) {
		mk_x[m] = p_centers[m].x;
		mk_y[m] = p_centers[m].y;
		float r = m < p_radii.size() ? p_radii[m] : 30.0f;
		mk_r2[m] = r * r;
	}
	std::fill(flags.begin(), flags.end(), 0);
	for (int &k : mk_count) {
		k = 0;
	}
}

void FluidSim::_update_markers() {
	const int n = (int)mk_x.size();
	for (int i = 0; i < count; i++) {
		const float xi = x[i], yi = y[i];
		uint8_t f = flags[i];
		for (int m = 0; m < n; m++) {
			const uint8_t bit = uint8_t(1u << m);
			if (f & bit) {
				continue;
			}
			float dx = xi - mk_x[m], dy = yi - mk_y[m];
			if (dx * dx + dy * dy < mk_r2[m]) {
				f |= bit;
				mk_count[m]++;
			}
		}
		flags[i] = f;
	}
}

PackedInt32Array FluidSim::get_marker_counts() const {
	PackedInt32Array out;
	out.resize(mk_x.size());
	for (int m = 0; m < (int)mk_x.size(); m++) {
		out.set(m, mk_count[m]);
	}
	return out;
}

float FluidSim::get_average_speed() const {
	if (count == 0) {
		return 0.0f;
	}
	double s = 0.0;
	for (int i = 0; i < count; i++) {
		s += std::sqrt(vx[i] * vx[i] + vy[i] * vy[i]);
	}
	return float(s / count);
}

void FluidSim::_build_grid() {
	const float inv_h = 1.0f / h;
	std::fill(cell_count.begin(), cell_count.end(), 0);
	for (int i = 0; i < count; i++) {
		int cx = clampi(int(x[i] * inv_h), 0, gw - 1);
		int cy = clampi(int(y[i] * inv_h), 0, gh - 1);
		int c = cy * gw + cx;
		cell_of[i] = c;
		cell_count[c]++;
	}
	const int ncell = gw * gh;
	cell_start[0] = 0;
	for (int c = 0; c < ncell; c++) {
		cell_start[c + 1] = cell_start[c] + cell_count[c];
	}
	// Counting sort: physically reorder particles by cell for cache-friendly
	// neighbour loops (each 3-cell row becomes one contiguous range).
	std::fill(cell_count.begin(), cell_count.end(), 0);
	for (int i = 0; i < count; i++) {
		int c = cell_of[i];
		int dst = cell_start[c] + cell_count[c]++;
		order[dst] = i;
	}
	for (int k = 0; k < count; k++) {
		int i = order[k];
		tx[k] = x[i];
		ty[k] = y[i];
		tpx[k] = px[i];
		tpy[k] = py[i];
		tflags[k] = flags[i];
	}
	flags.swap(tflags);
	x.swap(tx);
	y.swap(ty);
	px.swap(tpx);
	py.swap(tpy);
	// cell_of in sorted order
	for (int c = 0; c < ncell; c++) {
		for (int k = cell_start[c]; k < cell_start[c + 1]; k++) {
			cell_of[k] = c;
		}
	}
}

void FluidSim::_relax() {
	const float h2 = h * h;
	const float inv_h = 1.0f / h;
	int nj[MAX_NEIGHBOURS];
	float nq[MAX_NEIGHBOURS], nux[MAX_NEIGHBOURS], nuy[MAX_NEIGHBOURS];
	float *X = x.data();
	float *Y = y.data();
	const int *CS = cell_start.data();

	for (int i = 0; i < count; i++) {
		const int c = cell_of[i];
		const int cx = c % gw, cy = c / gw;
		const int xa = cx > 0 ? cx - 1 : 0;
		const int xb = cx < gw - 1 ? cx + 1 : gw - 1;
		const int ya = cy > 0 ? cy - 1 : 0;
		const int yb = cy < gh - 1 ? cy + 1 : gh - 1;
		const float xi = X[i], yi = Y[i];
		float rho = 0.0f, rho_near = 0.0f;
		int n = 0;
		for (int ry = ya; ry <= yb && n < MAX_NEIGHBOURS; ry++) {
			const int start = CS[ry * gw + xa];
			const int end = CS[ry * gw + xb + 1];
			for (int j = start; j < end; j++) {
				if (j == i) {
					continue;
				}
				float dx = X[j] - xi, dy = Y[j] - yi;
				float r2 = dx * dx + dy * dy;
				if (r2 >= h2 || r2 < 1e-8f) {
					continue;
				}
				float r = std::sqrt(r2);
				float q = 1.0f - r * inv_h;
				float q2 = q * q;
				rho += q2;
				rho_near += q2 * q;
				float inv_r = 1.0f / r;
				nj[n] = j;
				nq[n] = q;
				nux[n] = dx * inv_r;
				nuy[n] = dy * inv_r;
				if (++n >= MAX_NEIGHBOURS) {
					break;
				}
			}
		}
		const float P = stiffness * (rho - rest_density);
		const float Pn = near_stiffness * rho_near;
		float dxi = 0.0f, dyi = 0.0f;
		for (int k = 0; k < n; k++) {
			const float q = nq[k];
			const float D = 0.5f * (P * q + Pn * q * q);
			const float ddx = D * nux[k], ddy = D * nuy[k];
			X[nj[k]] += ddx;
			Y[nj[k]] += ddy;
			dxi -= ddx;
			dyi -= ddy;
		}
		X[i] = xi + dxi;
		Y[i] = yi + dyi;
	}
}

void FluidSim::_collide() {
	const float pr = particle_radius;
	const float minx = pr, maxx = world_size.x - pr;
	const float miny = pr, maxy = world_size.y - pr;
	const float inv_sc = 1.0f / seg_cell;
	const float keep = 1.0f - wall_friction;
	const bool have_segs = !segs.empty();

	const float max_move = 0.5f * h;
	const float mm2 = max_move * max_move;
	for (int i = 0; i < count; i++) {
		float xi = x[i], yi = y[i];
		// Cap how far a particle can travel in one step (gravity + pressure),
		// so nothing can jump through a wall in a single step.
		{
			float mx = xi - px[i], my = yi - py[i];
			float m2 = mx * mx + my * my;
			if (m2 > mm2) {
				float k = max_move / std::sqrt(m2);
				xi = px[i] + mx * k;
				yi = py[i] + my * k;
				x[i] = xi;
				y[i] = yi;
			}
		}
		bool hit = false;
		float nxs = 0, nys = 0; // accumulated contact normal
		if (have_segs) {
			int cx = clampi(int(xi * inv_sc), 0, seg_gw - 1);
			int cy = clampi(int(yi * inv_sc), 0, seg_gh - 1);
			int c = cy * seg_gw + cx;
			for (int k = seg_cell_start[c]; k < seg_cell_start[c + 1]; k++) {
				const Seg &s = segs[seg_cell_items[k]];
				const float R = s.r + pr;
				float dx = s.bx - s.ax, dy = s.by - s.ay;
				float t = s.len > 1e-4f ? ((xi - s.ax) * dx + (yi - s.ay) * dy) / (s.len * s.len) : 0.0f;
				if (t > 0.0f && t < 1.0f) {
					// Interior: push out on the side the particle came from,
					// so fast particles can't pop through thin lines.
					float side_prev = (px[i] - s.ax) * s.nx + (py[i] - s.ay) * s.ny;
					float sgn = side_prev >= 0.0f ? 1.0f : -1.0f;
					float d = ((xi - s.ax) * s.nx + (yi - s.ay) * s.ny) * sgn;
					if (d < R) {
						float push = R - d;
						xi += s.nx * sgn * push;
						yi += s.ny * sgn * push;
						nxs += s.nx * sgn;
						nys += s.ny * sgn;
						hit = true;
					}
				} else {
					// Rounded end caps.
					float ex = t <= 0.0f ? s.ax : s.bx;
					float ey = t <= 0.0f ? s.ay : s.by;
					float ddx = xi - ex, ddy = yi - ey;
					float d2 = ddx * ddx + ddy * ddy;
					if (d2 < R * R) {
						float d = std::sqrt(d2);
						float ux = d > 1e-5f ? ddx / d : 0.0f;
						float uy = d > 1e-5f ? ddy / d : -1.0f;
						xi += ux * (R - d);
						yi += uy * (R - d);
						nxs += ux;
						nys += uy;
						hit = true;
					}
				}
			}
		}
		if (xi < minx) {
			xi = minx;
			nxs += 1.0f;
			hit = true;
		} else if (xi > maxx) {
			xi = maxx;
			nxs -= 1.0f;
			hit = true;
		}
		if (yi < miny) {
			yi = miny;
			nys += 1.0f;
			hit = true;
		} else if (yi > maxy) {
			yi = maxy;
			nys -= 1.0f;
			hit = true;
		}
		if (hit) {
			// Remove velocity into the wall, damp sliding a little.
			float vxi = xi - px[i], vyi = yi - py[i];
			float nl = std::sqrt(nxs * nxs + nys * nys);
			if (nl > 1e-5f) {
				float nx = nxs / nl, ny = nys / nl;
				float vn = vxi * nx + vyi * ny;
				float tvx = vxi - vn * nx, tvy = vyi - vn * ny;
				if (vn < 0.0f) {
					vn = 0.0f;
				}
				vxi = tvx * keep + vn * nx;
				vyi = tvy * keep + vn * ny;
				px[i] = xi - vxi;
				py[i] = yi - vyi;
			}
			x[i] = xi;
			y[i] = yi;
		}
	}
}

int FluidSim::count_in_rect(const Rect2 &p_rect) const {
	int n = 0;
	const float x0 = p_rect.position.x, y0 = p_rect.position.y;
	const float x1 = x0 + p_rect.size.x, y1 = y0 + p_rect.size.y;
	for (int i = 0; i < count; i++) {
		if (x[i] >= x0 && x[i] <= x1 && y[i] >= y0 && y[i] <= y1) {
			n++;
		}
	}
	return n;
}

PackedVector2Array FluidSim::get_positions() const {
	PackedVector2Array out;
	out.resize(count);
	for (int i = 0; i < count; i++) {
		out.set(i, Vector2(x[i], y[i]));
	}
	return out;
}

// ---------------------------------------------------------------- frame loop

void FluidSim::_ready() {
	_ensure_render();
	set_process(true);
}

void FluidSim::_process(double p_delta) {
	if (Engine::get_singleton()->is_editor_hint()) {
		return;
	}
	last_substeps = 0;
	if (!paused && count > 0) {
		const double step_dt = 1.0 / steps_per_second;
		accumulator += std::min(p_delta, 0.1);
		uint64_t t0 = Time::get_singleton()->get_ticks_usec();
		while (accumulator >= step_dt && last_substeps < max_substeps) {
			step_once();
			accumulator -= step_dt;
			last_substeps++;
		}
		// Drop time we couldn't simulate rather than spiralling.
		if (accumulator > step_dt) {
			accumulator = step_dt;
		}
		if (last_substeps > 0) {
			uint64_t t1 = Time::get_singleton()->get_ticks_usec();
			float ms = float(t1 - t0) / 1000.0f / last_substeps;
			last_step_ms = last_step_ms * 0.9f + ms * 0.1f;
		}
	}
	_upload_render();
}

void FluidSim::_notification(int p_what) {
	if (p_what == NOTIFICATION_DRAW) {
		_ensure_render();
		RenderingServer::get_singleton()->canvas_item_add_multimesh(get_canvas_item(), multimesh, blob_tex->get_rid());
	}
}

void FluidSim::_ensure_render() {
	if (render_ready) {
		return;
	}
	RenderingServer *rs = RenderingServer::get_singleton();
	// Soft round "blob": white, alpha falls off smoothly to 0 at the edge.
	// Added together these form a density field the water shader thresholds.
	const int S = 64;
	PackedByteArray data;
	data.resize(S * S * 4);
	uint8_t *d = data.ptrw();
	for (int j = 0; j < S; j++) {
		for (int i = 0; i < S; i++) {
			float u = (i + 0.5f) / S * 2.0f - 1.0f;
			float v = (j + 0.5f) / S * 2.0f - 1.0f;
			float r2 = u * u + v * v;
			float a = r2 < 1.0f ? (1.0f - r2) * (1.0f - r2) : 0.0f;
			int o = (j * S + i) * 4;
			d[o] = d[o + 1] = d[o + 2] = 255;
			d[o + 3] = uint8_t(std::lround(a * 255.0f));
		}
	}
	Ref<Image> img = Image::create_from_data(S, S, false, Image::FORMAT_RGBA8, data);
	blob_tex = ImageTexture::create_from_image(img);

	quad.instantiate();
	quad->set_size(Vector2(2 * draw_radius, 2 * draw_radius));
	multimesh = rs->multimesh_create();
	rs->multimesh_set_mesh(multimesh, quad->get_rid());
	rs->multimesh_allocate_data(multimesh, count, RenderingServer::MULTIMESH_TRANSFORM_2D, true, false);
	render_buf.resize(count * 12);
	render_ready = true;
	queue_redraw();
}

void FluidSim::_upload_render() {
	if (!render_ready || count == 0) {
		return;
	}
	float *b = render_buf.ptrw();
	const float inv_speed = 1.0f / max_speed;
	for (int i = 0; i < count; i++) {
		float *o = b + i * 12;
		o[0] = 1.0f;
		o[1] = 0.0f;
		o[2] = 0.0f;
		o[3] = x[i];
		o[4] = 0.0f;
		o[5] = 1.0f;
		o[6] = 0.0f;
		o[7] = y[i];
		float sp = std::sqrt(vx[i] * vx[i] + vy[i] * vy[i]) * inv_speed;
		o[8] = 1.0f; // R: density weight
		o[9] = sp > 1.0f ? 1.0f : sp; // G: speed weight (for foam)
		o[10] = 0.0f;
		o[11] = 0.3f; // blob strength (keeps the 8-bit buffer from saturating)
	}
	RenderingServer::get_singleton()->multimesh_set_buffer(multimesh, render_buf);
}
