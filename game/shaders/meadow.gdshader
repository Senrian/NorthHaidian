shader_type spatial;
render_mode diffuse_burley,specular_schlick_ggx;
uniform sampler2D turf : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D straw : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D soil : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D litter : source_color,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D veins : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D scuff : hint_normal,filter_linear_mipmap_anisotropic,repeat_enable;
uniform sampler2D wind : filter_linear_mipmap,repeat_enable;
uniform sampler2D canopy : hint_default_black,filter_linear_mipmap,repeat_disable;
uniform float season=0.;
uniform float wet=0.;
varying vec3 location;
void vertex(){
 location=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
void fragment(){
 vec2 p=location.xz;
 vec2 q=mat2(vec2(.8,.6),vec2(-.6,.8))*p;
 float crown=texture(canopy,(p+vec2(1810.,2620.))/vec2(2320.,3098.)).r;
 // Rotate and warp the different layers independently. Large changes in
 // soil cover follow actual stands of trees instead of a repeated turf tile.
 float clump=texture(wind,p*.00981).r;
 float moss=texture(wind,q*.0631+clump*.62).r;
 float gap=texture(wind,q*.2763+moss*.37).r;
 float dust=texture(wind,p*.837+gap*.13).r;
 float shade=smoothstep(.177,.942,crown);
 float root=smoothstep(.799,.973,crown+.112*(gap-.5)+.056*(dust-.5));
 vec2 warp=(vec2(clump,moss)-.5)*vec2(.373,.153);
 vec2 grass_uv=p*.32+warp;
 vec2 soil_uv=p*.474-warp*.512;
 vec3 grass=texture(turf,grass_uv).rgb*vec3(.446,.652,.426);
 vec3 dead=texture(straw,q*.293-warp*.73).rgb*vec3(.727,.758,.522);
 vec3 track=texture(soil,soil_uv).rgb;
 vec3 leaves=texture(litter,q*.49+warp.yx*.423).rgb;
 float dry=.6*moss+.29*clump+.16*gap+.18*season-.192*shade;
 vec3 cover=mix(grass,dead,smoothstep(.26,.73,dry));
 float patch=smoothstep(.502,.671,.46*clump+.19*moss+.237*gap+.14*dust);
 float windrow=.535*moss+.241*gap+.143*dust+leaves.g*.858+season*.112+.134*shade;
 float shed=smoothstep(.526,.739,windrow);
 vec3 loam=mix(track,leaves*1.193,shed);
 vec3 humus=mix(track*vec3(.782,.797,.713),leaves,mix(.38,.87,shed));
 loam=mix(loam,humus,root);
 float litter_mask=clamp(.05+.707*patch+.287*shed+.213*shade+.728*root,0.,1.);
 vec3 col=mix(cover,loam,litter_mask);
 vec2 normal=mix(texture(veins,grass_uv).rg,texture(scuff,soil_uv).rg,litter_mask)-.5;
 NORMAL=normalize((VIEW_MATRIX*vec4(normal.x*1.49,1.,-normal.y*1.49,0.)).xyz);
 ALBEDO=col*(.67+.47*clump+.22*gap)*(1.-wet*.37)*(1.-.118*shade-.094*root);
 AO=1.-.107*shade-.146*root;
 AO_LIGHT_AFFECT=.18;
 // Damp grass and litter scatter highlights over many tiny surfaces.
 // Reserve the smoother reflections for worn, exposed patches of soil.
 float bare=litter_mask*(1.-shed)*(.61+.39*patch);
 ROUGHNESS=.958-wet*(.114+.132*bare);
 SPECULAR=.127+wet*(.027+.057*bare);
}
