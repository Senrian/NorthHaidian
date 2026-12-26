shader_type canvas_item;
render_mode unshaded;
uniform bool grid=true;
void fragment(){
 vec2 p=abs(UV-.5);
 vec2 pixels=1./SCREEN_PIXEL_SIZE;
 vec2 d=abs(p-vec2(1./6.))*pixels;
 float line=1.-smoothstep(.19,.95,min(d.x,d.y));
 vec2 band=p*pixels;
 vec2 frame=abs(band-vec2(34.,24.));
 float bracket=(1.-smoothstep(.55,1.52,min(frame.x,frame.y)))*step(max(frame.x,frame.y),11.)*step(band.x,35.)*step(band.y,25.);
 float point=1.-smoothstep(1.,1.93,length(band));
 float alpha=max(.197*line,max(.866*bracket,point));
 COLOR=vec4(vec3(1.,.972,.839),grid?alpha:0.);
}