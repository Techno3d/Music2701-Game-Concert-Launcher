shader_type canvas_item;

uniform sampler2D[12] textures;
uniform vec2 counts;
uniform float angle_deg = 0; 
uniform float scale = 1.;
uniform vec2 move_dir;

void fragment() {
	// Called for every pixel the material is visible on.
	float angle = angle_deg * PI/180.;
	//angle = atan(move_dir.y/move_dir.x);
	vec2 fake_uv = mat2(vec2(cos(angle),sin(angle)),vec2(sin(angle),-cos(angle)))*UV + TIME*move_dir*scale;
	vec2 recounts = mix(counts.xy, counts.yx, angle/(2.*PI));
	int which_tile = int(mod(trunc(mod(fake_uv.x*recounts.x, 24))+trunc(mod(fake_uv.y*recounts.y,36)),12));
	vec4 color = texture(textures[which_tile], fract(fake_uv*recounts));
	color.a = min(0.4, color.a);
	COLOR = color;
}
