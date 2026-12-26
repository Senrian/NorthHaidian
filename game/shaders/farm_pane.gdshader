shader_type spatial;
render_mode cull_disabled, blend_mix, depth_draw_never, specular_schlick_ggx;
uniform sampler2D dust : repeat_enable, filter_linear_mipmap;
uniform float wet=0.;
uniform float warmth=.28;
varying vec3 p;
void vertex(){p=VERTEX;}
void fragment(){
    vec2 q=p.xy;
    float mark=clamp(.41+7.743*(texture(dust,q*vec2(.853,.337)).r-.49),.0,1.);
    float trace=clamp(.342+8.776*(texture(dust,q*vec2(3.084,.953)+.52).r-.488),.0,1.);
    float bands=abs(p.x)<2.33 ? 2. : 4.;
    float x=fract(UV.x*bands);
    float edge=min(min(x,1.-x),min(UV.y,1.-UV.y)*3.41);
    float cloud=(1.-smoothstep(.026,.124,edge))*(.468+.532*mark);
    float drip=wet*smoothstep(.793,.912,trace+.118*mark)*(.118+.882*cloud)*.183;
    float oblique=1.-clamp(abs(dot(NORMAL,VIEW)),0.,1.);
    float fresnel=oblique*oblique;
    float lamp=min(abs(abs(q.x)-4.45),abs(q.x));
    float spread=exp(-lamp*lamp*.372-(q.y-2.443)*(q.y-2.443)*2.34);
    float source=FRONT_FACING ? 1. : .095;
    // A little of the actual interior light scatters at the dusty perimeter.
    // Looking out from a darkened room still gives a clear view of the yard.
    EMISSION=vec3(.861,.389,.127)*warmth*source*(.112+.77*spread+.126*cloud);
    ALBEDO=mix(vec3(.122,.151,.152),vec3(.24,.227,.196),cloud);
    ROUGHNESS=clamp(.151+.069*mark+.217*cloud-.06*wet,.097,.477);
    SPECULAR=.441;
    ALPHA=clamp(.083+.227*fresnel+.099*cloud+drip+.032*spread*warmth,.04,.422);
}
