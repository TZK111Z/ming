shader_type spatial;
render_mode unshaded,cull_disabled,shadows_disabled;
uniform float safe_mode=.0;
uniform float time_s=.0;
uniform float power=1.;
uniform vec3 amber : source_color = vec3(1.,.53,.12);
varying float gain;
void vertex() {
    vec3 origin=MODEL_MATRIX[3].xyz;
    float d=distance(CAMERA_POSITION_WORLD,origin);
    float pulse=.774+.221*cos(1.77*time_s+origin.z*.029);
    gain=power*mix(pulse,.71,safe_mode);
    float growth=1.+clamp(d-11.,.0,112.)*.0231;
    VERTEX*=growth;
}
void fragment() {
    ALBEDO=amber*gain;
    EMISSION=amber*gain*3.15;
}
