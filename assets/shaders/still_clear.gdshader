shader_type spatial;
render_mode diffuse_lambert, specular_disabled, fog_disabled;
// still.gdshader for what must be seen from anywhere: towers, long walls, the fort. Neither the fog nor the low
// mist takes them.
#define CLEAR
#include "res://assets/shaders/still.gdshaderinc"
