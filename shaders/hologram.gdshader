// BORROWED SECONDS 3D - Mara's hologram (Claude Duet reference). Put on every surface of bs3d_npc_mara.glb
// as material_override. Additive, unshaded, fresnel edge + scanlines + slow flicker + small vertical glitch.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
uniform vec4 holo_color : source_color = vec4(0.10, 0.85, 1.0, 1.0);
uniform float edge_power = 2.0;
uniform float scan_density = 0.25;   // screen-space lines per pixel
uniform float flicker = 0.12;
uniform float glitch = 0.015;
void vertex() {
	float g = step(0.97, fract(sin(floor(TIME * 7.0) * 12.9898) * 43758.5453));
	VERTEX.x += g * glitch * sin(VERTEX.y * 40.0 + TIME * 30.0);
}
void fragment() {
	float fr = pow(1.0 - abs(dot(NORMAL, VIEW)), edge_power);
	float sl = 0.6 + 0.4 * step(0.5, fract(FRAGCOORD.y * scan_density - TIME * 0.6));
	float fl = 1.0 - flicker * step(0.92, fract(sin(floor(TIME * 13.0)) * 9871.13));
	ALBEDO = holo_color.rgb * (0.25 + 1.6 * fr) * sl * fl;
}
