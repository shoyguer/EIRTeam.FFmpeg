#[compute]
#version 450

// Invocations in the (x, y, z) dimension
layout(local_size_x = 8, local_size_y = 8, local_size_z = 1) in;

// Our textures
layout(r8, set = 0, binding = 0) uniform restrict readonly image2D tex_y;
layout(r8, set = 1, binding = 0) uniform restrict readonly image2D tex_u;
layout(r8, set = 2, binding = 0) uniform restrict readonly image2D tex_v;
layout(r8, set = 3, binding = 0) uniform restrict readonly image2D tex_a;
layout(rgba8, set = 4, binding = 0) uniform restrict writeonly image2D output_image;

layout(push_constant, std430) uniform Params {
	uint use_alpha;
	// 0 means BT601. 1 means BT709. 2 means BT2020.
	uint color_space;
	// 0 means limited. 1 means full.
	uint color_range;
	uint padding;
}
params;

// Studio range MPEG limited coding from ITU R BT601.
const float BYTE_MAX = 255.0;
const float LIMITED_Y_OFFSET = 16.0;
const float LIMITED_Y_SPAN = 219.0;
const float LIMITED_C_OFFSET = 128.0;
const float LIMITED_C_SPAN = 224.0;

// Primary coefficients from ITU R BT601, BT709, and BT2020.
// Build the matrix from Kr and Kb. Kg equals 1 minus Kr minus Kb.
// Center U and V at zero before you apply the matrix.
const float KR_BT601 = 0.299;
const float KB_BT601 = 0.114;
const float KR_BT709 = 0.2126;
const float KB_BT709 = 0.0722;
const float KR_BT2020 = 0.2627;
const float KB_BT2020 = 0.0593;

void main() {
	ivec2 uv = ivec2(gl_GlobalInvocationID.xy);
	ivec2 uv_chroma = ivec2(gl_GlobalInvocationID.xy) / 2;

	float y = imageLoad(tex_y, uv).r;
	float u = imageLoad(tex_u, uv_chroma).r;
	float v = imageLoad(tex_v, uv_chroma).r;

	if (params.color_range == 0u) {
		// Convert limited TV range into full luma and chroma.
		y = (y * BYTE_MAX - LIMITED_Y_OFFSET) / LIMITED_Y_SPAN;
		u = (u * BYTE_MAX - LIMITED_C_OFFSET) / LIMITED_C_SPAN;
		v = (v * BYTE_MAX - LIMITED_C_OFFSET) / LIMITED_C_SPAN;
	} else {
		u = u - 0.5;
		v = v - 0.5;
	}

	float kr;
	float kb;
	if (params.color_space == 2u) {
		kr = KR_BT2020;
		kb = KB_BT2020;
	} else if (params.color_space == 1u) {
		kr = KR_BT709;
		kb = KB_BT709;
	} else {
		kr = KR_BT601;
		kb = KB_BT601;
	}

	float kg = 1.0 - kr - kb;
	float rv = 2.0 * (1.0 - kr);
	float gu = 2.0 * kb * (1.0 - kb) / kg;
	float gv = 2.0 * kr * (1.0 - kr) / kg;
	float bu = 2.0 * (1.0 - kb);

	vec4 rgba;
	rgba.r = y + rv * v;
	rgba.g = y - gu * u - gv * v;
	rgba.b = y + bu * u;

	if (params.use_alpha != 0u) {
		rgba.a = imageLoad(tex_a, uv).r;
	} else {
		rgba.a = 1.0;
	}
	imageStore(output_image, uv, rgba);
}
