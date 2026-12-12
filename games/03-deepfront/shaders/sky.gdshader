shader_type sky;
uniform vec3 zenith : source_color = vec3(0.06,0.11,0.24);
uniform vec3 horizon : source_color = vec3(0.91,0.57,0.4);
uniform vec3 planet : source_color = vec3(0.62,0.29,0.2);
uniform vec3 direction = vec3(0.42,0.38,-1.0);
uniform float radius = 0.22;
uniform float stars = 0.42;

void sky() {
	vec3 d = EYEDIR;
	vec3 col = mix(horizon,zenith,pow(smoothstep(-0.14,0.49,d.y),0.54));
	vec3 hashpos = floor(d*490.0);
	float seed = fract(sin(dot(hashpos,vec3(14.13,42.7,11.5)))*13524.2);
	col += smoothstep(0.9984,1.0,seed) * stars * 0.8;
	vec3 e = normalize(direction);
	vec3 side = normalize(cross(e,vec3(0.,1.,0.)));
	vec3 up = cross(side,e);
	vec2 p = vec2(dot(d,side),dot(d,up))/radius;
	p = mat2(vec2(0.955,0.296),vec2(-0.296,0.955))*p;
	float rad = length(p);
	float ring = length(p*vec2(1.,4.7));
	if (dot(d,e)>0.0){
		if (rad<1.0){
			vec3 n = vec3(p,sqrt(1.0-rad*rad));
			float light = max(0.,dot(n,normalize(vec3(-0.68,0.53,0.35))));
			float bands = sin(p.y*22.+cos(p.x*4.)*0.6)+0.55*sin(p.y*51.+p.x);
			col = mix(zenith,planet,0.14+light*(0.78+bands*0.08));
			col += pow(rad,12.)*planet*0.5;
		}
		if ((p.y<0.0 || rad>1.0) && ring>1.25 && ring<1.78){
			float f = (ring>1.62 && ring<1.67)?0.09:0.52+0.11*sin(ring*178.);
			col = mix(col,planet+vec3(0.14),f);
		}
	}
	float sun = max(0.0,dot(normalize(vec3(-0.54,0.55,-0.7)),d));
	col += vec3(1.,0.83,0.52)*(pow(sun,70.)*0.37+smoothstep(0.997,0.9975,sun));
	COLOR = col;
}
