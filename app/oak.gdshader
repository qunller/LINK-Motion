shader_type spatial;
uniform vec3 tint : source_color;
uniform float variant;
void fragment(){
	vec2 p = UV;
	float jitter = sin(p.x*9.+variant)*.037+sin(p.x*21.+p.y*4.)*.009;
	float y = floor((p.y+jitter)*23.);
	float x = floor(p.x*18.);
	float grain = fract(sin(dot(vec2(floor(x/4.),y),vec2(64.5,32.7))+variant)*819.54);
	float bevel = smoothstep(0.,.028,min(p.y,1.-p.y))*smoothstep(0.,.008,min(p.x,1.-p.x));
	ALBEDO = tint*(.84+.24*grain)*(.52+.48*bevel);
	ROUGHNESS = .89;
}
