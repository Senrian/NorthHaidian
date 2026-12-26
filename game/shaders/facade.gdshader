shader_type spatial;

// All distances are in metres. The rays for the suspended ceiling continue
// across adjacent panes, so fluorescent strips stay fixed as you walk past.
uniform vec3 color_glass : source_color;
uniform float lights;
uniform float storey = 3.9;
uniform float bay_width = 1.56;
varying vec3 p;
varying vec3 norm;

void vertex() {
    p = (MODEL_MATRIX * vec4(VERTEX, 1.)).xyz;
    norm = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

float rand(vec2 v) {
    vec3 r = fract(v.xyx * vec3(.1031, .11369, .13787));
    r += dot(r, r.yzx + 19.19);
    return fract((r.x + r.y) * r.z);
}

float band(float delta, float half_width, float aa) {
    return (1. - smoothstep(max(half_width-aa, 0.), half_width+aa, abs(delta)))
        * min(1., 1.4*half_width/aa);
}

void fragment() {
    vec3 eye = normalize(CAMERA_POSITION_WORLD-p);
    bool side = abs(norm.x) > .6;
    float wall = floor((side ? p.x : p.z) * 2. + .13);
    float along = side ? p.z : p.x;
    float variant = rand(vec2(wall, floor(norm.z*1.7)));
    float width = bay_width * mix(.95, 1.12, variant);
    bool ground = p.y < 4.3;
    float level = ground ? -1. : floor((p.y-4.78)/storey);
    float height = ground ? 4.2 : storey;
    float y = ground ? p.y : p.y-4.78-level*storey;
    float pane = floor(along/width);
    float seed = rand(vec2(pane, level)+wall);
    float row = rand(vec2(wall, level));
    float group = rand(vec2(floor((pane+2.*row)/3.), level)+wall*1.57);
    float x = along-pane*width;
    float dx = min(x,width-x);
    float dy = min(y,height-y);
    vec2 aa = max(fwidth(vec2(along, p.y))*.65, vec2(.002));
    float fade = 1.-smoothstep(.06,.27,max(aa.x,aa.y));
    float jamb = band(dx,.035,aa.x);
    float rail = band(dy,.067,aa.y);
    float top = mix(.70,.84,variant);
    float transom = band(y-height*top,.031,aa.y);
    float frame = max(max(jamb,rail),transom);
    float vision = 1.-frame;

    vec2 dir = -vec2(side ? eye.z : eye.x,eye.y)/max(.12,dot(eye,norm));
    float ceiling_y = height-.25;
    float depth = clamp((ceiling_y-y)/max(.02,dir.y),0.,5.);
    float soffit = smoothstep(ceiling_y-.1,ceiling_y+.08,y+dir.y*5.);
    vec2 q = vec2(along+dir.x*depth, depth);
    vec2 grid = abs(fract(q/vec2(2.65,1.88)+.5)-.5)*vec2(2.65,1.88);
    vec2 footprint = min(fwidth(q)*.55+.006,vec2(.94));
    float panel = band(grid.x,.57,footprint.x)*band(grid.y-.83,.135,footprint.y);
    panel *= soffit*fade*smoothstep(.36,.86,depth);
    float corridor = .74+.26*smoothstep(.0,.12,abs(fract(q.x/4.7)-.5));
    float floor_y = y + dir.y*2.1;
    float desk = (1.-smoothstep(.84,.91,floor_y)) * fade;
    float monitor = band(floor_y-1.13,.18,.04+aa.y)
        * band(fract((along+dir.x*2.1)/1.66)-.5,.174,.03+aa.x) * fade;
    float furnishing = max(desk,monitor);

    // Roller shades are set by room. Slats resolve to their average beyond
    // walking distance instead of disappearing or producing moire.
    float drop = ground ? 0. : smoothstep(.37,.96,group*.87+seed*.13);
    float hem = height-.15-2.64*drop;
    float shade = smoothstep(hem-.012-aa.y,hem+.012+aa.y,y)*step(.08,drop);
    float blades = .9+.1*sin((p.y+seed*.1)*123.)*(1.-smoothstep(.005,.028,aa.y));
    float on = ground ? .86 : smoothstep(.19,.32,rand(vec2(floor(pane*.33),level)+wall*.51));
    vec3 tint = mix(vec3(1.,.66,.38),vec3(.73,.88,1.),.69*row+.26*group);
    vec3 interior = color_glass*.5+vec3(.017,.025,.033);
    interior *= (.46+.54*group+.24*seed) * (1.-.8*furnishing);
    interior += tint * (.085*soffit*corridor+.015*row);
    interior = mix(interior, mix(vec3(.15,.175,.18),vec3(.31,.291,.25),row)*blades,shade*.84);
    float spandrel = ground ? 0. : (1.-smoothstep(.39,.46+aa.y,y));
    interior = mix(interior,.62*color_glass+vec3(.018,.026,.036),spandrel);
    float reveal = (.73+.27*smoothstep(.015,.094,dx))*(.62+.38*smoothstep(.04,.25,dy));
    vec3 metal = vec3(.053,.065,.075)+.093*band(dx-.026,.007,aa.x);
    ALBEDO = mix(interior*reveal,metal,frame);
    ROUGHNESS = mix(.076+.058*seed+.05*spandrel,.38,frame);
    METALLIC = mix(.18+.17*variant,.58,frame);
    SPECULAR = .82;

    // Small variations in pane curvature break up the reflected skyline.
    vec3 right = side ? vec3(0.,0.,1.) : vec3(1.,0.,0.);
    vec2 tilt = (vec2(x/width,y/height)-.5)*.020 + vec2(seed-.5,group-.5)*.008;
    vec3 bent = normalize(norm+(right*tilt.x+vec3(0.,tilt.y,0.))*vision*fade);
    NORMAL = normalize((VIEW_MATRIX*vec4(bent,0.)).xyz);
    float lamps = (lights+.40)*panel*1.65;
    float ambient = lights*(.087+.19*group+.094*soffit)+.014*group;
    float transmission = (1.-.92*shade)*(1.-.9*furnishing)*(1.-.94*spandrel);
    EMISSION = tint*vision*reveal*(on*(lamps+ambient)*transmission+.005);
}
