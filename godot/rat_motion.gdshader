shader_type canvas_item;
uniform float phase = 0.0;
uniform float strength = 0.75;
uniform float walking = 0.0;
void vertex() {
	float t = TIME + phase;
	float upper = 1.0 - UV.y;
	float step_wave = sin(t * 15.0);
	VERTEX.x += strength * upper * sin(t * 2.2) * 1.5;
	VERTEX.y += strength * upper * sin(t * 3.5) * 1.1;
	VERTEX.x += walking * sin(t * 15.0 + UV.y * 3.0) * 3.0 * upper;
	VERTEX.y -= walking * abs(step_wave) * 3.0;
}
