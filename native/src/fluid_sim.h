#pragma once

#include <godot_cpp/classes/image_texture.hpp>
#include <godot_cpp/classes/node2d.hpp>
#include <godot_cpp/classes/quad_mesh.hpp>
#include <godot_cpp/variant/packed_float32_array.hpp>
#include <godot_cpp/variant/packed_int32_array.hpp>
#include <godot_cpp/variant/packed_vector2_array.hpp>
#include <godot_cpp/variant/rect2.hpp>
#include <godot_cpp/variant/rid.hpp>

#include <cstdint>
#include <vector>

namespace godot {

// 2D particle fluid using Clavet et al. "double density relaxation"
// (a position-based SPH variant, popular for games: stable, cheap, splashy).
// Everything runs on the CPU in a single thread with a uniform grid for
// neighbour search, and particles are drawn in one MultiMesh call.
class FluidSim : public Node2D {
	GDCLASS(FluidSim, Node2D)

public:
	FluidSim();
	~FluidSim();

	void reset(int p_count, const Rect2 &p_spawn);
	void set_positions(const PackedVector2Array &p_points);
	// p_points holds segment endpoint pairs (a0, b0, a1, b1, ...),
	// p_radii one collision radius per segment.
	void set_segments(const PackedVector2Array &p_points, const PackedFloat32Array &p_radii);
	int count_in_rect(const Rect2 &p_rect) const;
	PackedVector2Array get_positions() const;
	float get_average_speed() const;
	int get_particle_count() const { return count; }
	float get_last_step_ms() const { return last_step_ms; }
	int get_last_substeps() const { return last_substeps; }
	void step_once();
	// Marker rings: up to 8 circles. Each particle remembers which markers it
	// has passed through, so get_marker_counts() says how many distinct
	// particles went through each ring.
	void set_markers(const PackedVector2Array &p_centers, const PackedFloat32Array &p_radii);
	PackedInt32Array get_marker_counts() const;

	void set_world_size(const Vector2 &p_size);
	Vector2 get_world_size() const { return world_size; }
	void set_radius(float p_h);
	float get_radius() const { return h; }
	void set_rest_density(float v) { rest_density = v; }
	float get_rest_density() const { return rest_density; }
	void set_stiffness(float v) { stiffness = v; }
	float get_stiffness() const { return stiffness; }
	void set_near_stiffness(float v) { near_stiffness = v; }
	float get_near_stiffness() const { return near_stiffness; }
	void set_gravity_px(const Vector2 &v) { gravity = v; }
	Vector2 get_gravity_px() const { return gravity; }
	void set_rest_damping(float v) { rest_damping = v; }
	float get_rest_damping() const { return rest_damping; }
	void set_viscosity(float v) { viscosity = v; }
	float get_viscosity() const { return viscosity; }
	void set_wall_friction(float v) { wall_friction = v; }
	float get_wall_friction() const { return wall_friction; }
	void set_particle_draw_radius(float v);
	float get_particle_draw_radius() const { return draw_radius; }
	void set_paused(bool v) { paused = v; }
	bool is_paused() const { return paused; }
	void set_steps_per_second(float v) { steps_per_second = v > 1.0f ? v : 1.0f; }
	float get_steps_per_second() const { return steps_per_second; }
	void set_max_substeps(int v) { max_substeps = v > 1 ? v : 1; }
	int get_max_substeps() const { return max_substeps; }

	void _ready() override;
	void _process(double p_delta) override;

protected:
	static void _bind_methods();
	void _notification(int p_what);

private:
	// Particle state (struct-of-arrays, reordered by grid cell every step).
	std::vector<float> x, y, px, py, vx, vy;
	std::vector<float> tx, ty, tpx, tpy; // scratch for reordering
	std::vector<uint8_t> flags, tflags; // marker bits per particle
	std::vector<int> cell_of, cell_start, cell_count, order;
	std::vector<float> mk_x, mk_y, mk_r2;
	int mk_count[8] = {};
	int count = 0;

	// Static collision segments, bucketed into a coarse grid.
	struct Seg {
		float ax, ay, bx, by, nx, ny, len, r;
	};
	std::vector<Seg> segs;
	std::vector<int> seg_cell_start, seg_cell_items;
	int seg_gw = 0, seg_gh = 0;
	float seg_cell = 32.0f;

	Vector2 world_size = Vector2(720, 1440);
	float h = 14.0f;
	float rest_density = 5.0f;
	float stiffness = 0.15f;
	float near_stiffness = 0.4f;
	Vector2 gravity = Vector2(0, 0.25f); // px / step^2
	float wall_friction = 0.05f;
	float viscosity = 0.3f; // XSPH velocity smoothing, 0..0.5
	float rest_damping = 0.15f; // extra damping for nearly-still particles
	float particle_radius = 3.5f; // collision radius against walls
	float max_speed = 6.0f; // px / step, prevents tunnelling
	int gw = 0, gh = 0;

	bool paused = false;
	float steps_per_second = 60.0f;
	int max_substeps = 2;
	double accumulator = 0.0;
	float last_step_ms = 0.0f;
	int last_substeps = 0;

	// Rendering
	float draw_radius = 11.0f;
	RID multimesh;
	Ref<QuadMesh> quad;
	Ref<ImageTexture> blob_tex;
	PackedFloat32Array render_buf;
	bool render_ready = false;

	void _rebuild_grid_dims();
	void _rebuild_segment_grid();
	void _build_grid();
	void _relax();
	void _collide();
	void _smooth_velocities();
	void _update_markers();
	void _ensure_render();
	void _upload_render();
};

} // namespace godot
